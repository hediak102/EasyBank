import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_colors.dart';
import '../data/models/compte.dart';
import '../data/models/transfert_response.dart';
import '../providers/deposit_provider.dart';
import '../widgets/receipt_row.dart';
import '../widgets/success_check.dart';

class TransferScreen extends StatefulWidget {
  final String? email;

  const TransferScreen({super.key, this.email});

  @override
  State<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends State<TransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _recipientController = TextEditingController();
  final _amountController = TextEditingController();
  final _motifController = TextEditingController();
  final List<_Beneficiary> _beneficiaries = [];
  String? _sourceAccount;
  _Beneficiary? _selectedBeneficiary;
  TransfertResponse? _response;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadAccounts();
      _loadBeneficiaries();
    });
  }

  @override
  void dispose() {
    _recipientController.dispose();
    _amountController.dispose();
    _motifController.dispose();
    super.dispose();
  }

  Future<void> _loadAccounts() async {
    final provider = context.read<DepositProvider>();
    final loaded = await provider.loadComptes();
    if (!mounted) return;
    if (loaded && provider.comptes.isNotEmpty) {
      setState(() => _sourceAccount ??= provider.comptes.first.nCompte);
    }
  }

  Future<void> _loadBeneficiaries() async {
    final email = widget.email;
    if (email == null || email.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getStringList(_beneficiaryStorageKey(email));
    if (!mounted || saved == null) return;

    final beneficiaries = saved.map((item) {
      final decoded = jsonDecode(item) as Map<String, dynamic>;
      return _Beneficiary(
        name: decoded['name'] as String,
        accountNumber: decoded['accountNumber'] as String,
      );
    }).toList();
    setState(() {
      _beneficiaries
        ..clear()
        ..addAll(beneficiaries);
    });
  }

  Future<void> _saveBeneficiaries() async {
    final email = widget.email;
    if (email == null || email.isEmpty) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      _beneficiaryStorageKey(email),
      _beneficiaries
          .map(
            (beneficiary) => jsonEncode({
              'name': beneficiary.name,
              'accountNumber': beneficiary.accountNumber,
            }),
          )
          .toList(),
    );
  }

  String _beneficiaryStorageKey(String email) =>
      'easybank_beneficiaries_${email.toLowerCase()}';

  String? _validateAmount(String? value) {
    final text = value?.trim().replaceAll(',', '.') ?? '';
    if (text.isEmpty) return 'Le montant est obligatoire.';
    final amount = double.tryParse(text);
    if (amount == null || amount <= 0) return 'Montant invalide.';
    if (!RegExp(r'^\d+([.,]\d{1,2})?$').hasMatch(value!.trim())) {
      return 'Le montant doit comporter au maximum deux décimales.';
    }
    if (amount > 10000) return 'Le montant ne doit pas dépasser 10000.';
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _sourceAccount == null) return;
    final provider = context.read<DepositProvider>();
    final destination = _recipientController.text.trim();
    if (destination == _sourceAccount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Vous ne pouvez pas envoyer de l’argent à votre propre compte.',
          ),
        ),
      );
      return;
    }
    if (provider.comptes.any((account) => account.nCompte == destination)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Vous ne pouvez pas ajouter votre propre compte comme bénéficiaire.',
          ),
        ),
      );
      return;
    }
    final destinationExists = await provider.verifierCompteDestination(
      destination,
    );
    if (!mounted) return;
    if (!destinationExists) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Compte destinataire introuvable.',
          ),
        ),
      );
      return;
    }

    final response = await provider.transferer(
      nCompteSource: _sourceAccount!,
      nCompteDestination: destination,
      montant: double.parse(_amountController.text.trim().replaceAll(',', '.')),
      motif: _motifController.text.trim(),
    );
    if (!mounted) return;
    if (response != null) {
      setState(() => _response = response);
    } else if (provider.errorMessage != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(provider.errorMessage!)));
    }
  }

  Future<void> _addBeneficiary() async {
    final beneficiary = await showDialog<_Beneficiary>(
      context: context,
      builder: (_) => const _AddBeneficiaryDialog(),
    );
    if (!mounted || beneficiary == null) return;

    final provider = context.read<DepositProvider>();
    if (provider.comptes.any(
      (account) => account.nCompte == beneficiary.accountNumber,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Vous ne pouvez pas ajouter votre propre compte comme bénéficiaire.',
          ),
        ),
      );
      return;
    }
    final accountExists = await provider.verifierCompteDestination(
      beneficiary.accountNumber,
    );
    if (!mounted) return;
    if (!accountExists) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Compte bénéficiaire introuvable.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _beneficiaries.add(beneficiary);
      _selectedBeneficiary = beneficiary;
      _recipientController.text = beneficiary.accountNumber;
    });
    await _saveBeneficiaries();
  }

  Future<void> _shareReceipt(TransfertResponse response) {
    final recipient =
        _selectedBeneficiary?.name ?? _maskAccount(response.compteDestination);
    final receipt = [
      'EasyBank - Reçu de virement',
      '',
      'Virement effectué',
      'Montant : ${_formatAmount(response.montant)}',
      'Vers : $recipient',
      'Compte destinataire : ${response.compteDestination}',
      'Motif : ${response.motif.isEmpty ? 'Sans motif' : response.motif}',
      'Date : ${_formatDate(response.date)}',
      'Frais de virement : 0,00 DT',
      'Référence : ${response.reference}',
      'Nouveau solde : ${_formatAmount(response.nouveauSolde)}',
    ].join('\n');

    return SharePlus.instance.share(ShareParams(text: receipt));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.text),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Envoyer de l’argent',
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: _response == null ? _buildForm() : _buildSuccess(_response!),
      ),
    );
  }

  Widget _buildForm() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Consumer<DepositProvider>(
          builder: (context, provider, _) => Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              children: [
                _AccountBanner(
                  account: provider.comptes
                      .where((account) => account.nCompte == _sourceAccount)
                      .firstOrNull,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Bénéficiaire',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                if (_beneficiaries.isEmpty)
                  TextFormField(
                    controller: _recipientController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.account_circle_outlined),
                      labelText: 'Numéro du compte destinataire',
                      border: OutlineInputBorder(),
                    ),
                    validator: _validateRecipient,
                  )
                else
                  DropdownButtonFormField<_Beneficiary>(
                    initialValue: _selectedBeneficiary,
                    isDense: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.account_circle_outlined),
                      labelText: 'Bénéficiaire',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(),
                    ),
                    items: _beneficiaries
                        .map(
                          (beneficiary) => DropdownMenuItem(
                            value: beneficiary,
                            child: Text(
                              '${beneficiary.name} · ${_shortAccount(beneficiary.accountNumber)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (beneficiary) {
                      if (beneficiary == null) return;
                      setState(() {
                        _selectedBeneficiary = beneficiary;
                        _recipientController.text = beneficiary.accountNumber;
                      });
                    },
                    validator: (value) =>
                        value == null ? 'Sélectionnez un bénéficiaire.' : null,
                  ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _addBeneficiary,
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Ajouter un bénéficiaire'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.accentGreen,
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Montant · DT',
                  style: TextStyle(color: AppColors.greyText),
                ),
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: '0,00',
                    suffixText: 'DT',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: _validateAmount,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _motifController,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    labelText: 'Motif (facultatif)',
                    hintText: 'Ex. Dîner de samedi',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().length > 255) {
                      return 'Le motif ne doit pas dépasser 255 caractères.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                _TransferSummary(
                  amount: _amountController.text,
                  balance: provider.comptes
                      .where((account) => account.nCompte == _sourceAccount)
                      .firstOrNull
                      ?.solde,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: provider.isLoading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.darkGreen,
                    minimumSize: const Size.fromHeight(54),
                    shape: const StadiumBorder(),
                  ),
                  child: provider.isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Envoyer l’argent',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSuccess(TransfertResponse response) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Column(
              children: [
                const SuccessCheck(),
                const SizedBox(height: 20),
                const Text(
                  'Virement effectué avec succès',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _formatAmount(response.montant),
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.cardShadow,
                        blurRadius: 20,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.only(top: 18),
                          child: Text(
                            'Détails de l’opération',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      ReceiptRow(label: 'Statut', value: 'Effectué'),
                      ReceiptRow(
                        label: 'Vers',
                        value: _maskAccount(response.compteDestination),
                      ),
                      ReceiptRow(
                        label: 'Depuis',
                        value: _maskAccount(_sourceAccount ?? ''),
                      ),
                      ReceiptRow(
                        label: 'Date',
                        value: _formatDate(response.date),
                      ),
                      ReceiptRow(label: 'Motif', value: response.motif),
                      const ReceiptRow(
                        label: 'Frais de virement',
                        value: '0,00 DT',
                      ),
                      ReceiptRow(
                        label: 'Référence',
                        value: response.reference,
                        singleLine: true,
                      ),
                      ReceiptRow(
                        label: 'Nouveau solde',
                        value: _formatAmount(response.nouveauSolde),
                        emphasized: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 54,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.darkGreen,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text(
                    'Retour à l’accueil',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.text,
                    side: const BorderSide(color: AppColors.background),
                    backgroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => _shareReceipt(response),
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: const Text(
                    'Partager le reçu',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatAmount(double amount) {
    return '${amount.toStringAsFixed(2).replaceAll('.', ',')} DT';
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}.'
        '${local.month.toString().padLeft(2, '0')}.'
        '${local.year} · '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  String _maskAccount(String account) {
    if (account.length <= 4) return account;
    return 'Compte EasyBank ···· ${account.substring(account.length - 4)}';
  }

  String _shortAccount(String account) {
    if (account.length <= 4) return account;
    return '•••• ${account.substring(account.length - 4)}';
  }

  String? _validateRecipient(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Le compte destinataire est obligatoire.';
    }
    if (!RegExp(r'^\d{12}$').hasMatch(value.trim())) {
      return 'Le numéro doit contenir 12 chiffres.';
    }
    return null;
  }
}

class _Beneficiary {
  final String name;
  final String accountNumber;

  const _Beneficiary({required this.name, required this.accountNumber});
}

class _AddBeneficiaryDialog extends StatefulWidget {
  const _AddBeneficiaryDialog();

  @override
  State<_AddBeneficiaryDialog> createState() => _AddBeneficiaryDialogState();
}

class _AddBeneficiaryDialogState extends State<_AddBeneficiaryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _accountController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _accountController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      _Beneficiary(
        name: _nameController.text.trim(),
        accountNumber: _accountController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ajouter un bénéficiaire'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Nom du bénéficiaire',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Le nom est obligatoire.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _accountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Numéro de compte',
                hintText: '12 chiffres',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Le numéro est obligatoire.';
                }
                if (!RegExp(r'^\d{12}$').hasMatch(value.trim())) {
                  return 'Le numéro doit contenir 12 chiffres.';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _save,
          style: FilledButton.styleFrom(backgroundColor: AppColors.darkGreen),
          child: const Text('Ajouter'),
        ),
      ],
    );
  }
}

class _AccountBanner extends StatelessWidget {
  final Compte? account;

  const _AccountBanner({required this.account});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.cardShadowStrong),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.account_balance_wallet_outlined,
            color: AppColors.accentGreen,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account == null
                      ? 'Depuis mon compte'
                      : 'Depuis le compte ${account!.typeCompte}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  account == null
                      ? 'Chargement du compte...'
                      : 'Disponible avant virement : ${account!.solde.toStringAsFixed(2).replaceAll('.', ',')} DT',
                  style: const TextStyle(
                    color: AppColors.greyText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TransferSummary extends StatelessWidget {
  final String amount;
  final double? balance;

  const _TransferSummary({required this.amount, required this.balance});

  @override
  Widget build(BuildContext context) {
    final parsed = double.tryParse(amount.trim().replaceAll(',', '.'));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _SummaryRow(label: 'Frais de virement', value: '0,00 DT'),
          _SummaryRow(
            label: 'Total à envoyer',
            value: parsed == null
                ? '0,00 DT'
                : '${parsed.toStringAsFixed(2).replaceAll('.', ',')} DT',
          ),
          _SummaryRow(
            label: 'Solde après virement',
            value: parsed == null || balance == null
                ? '—'
                : '${(balance! - parsed).toStringAsFixed(2).replaceAll('.', ',')} DT',
          ),
          const _SummaryRow(label: 'Délai', value: 'Virement instantané'),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.greyText)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
