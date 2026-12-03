import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../data/models/compte.dart';
import '../data/models/retrait_response.dart';
import '../providers/deposit_provider.dart';
import '../widgets/account_selector_card.dart';
import '../widgets/amount_display.dart';
import '../widgets/quick_amount_chip.dart';
import '../widgets/receipt_row.dart';
import '../widgets/success_check.dart';

class WithdrawalScreen extends StatefulWidget {
  const WithdrawalScreen({super.key});

  @override
  State<WithdrawalScreen> createState() => _WithdrawalScreenState();
}

class _WithdrawalScreenState extends State<WithdrawalScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  String? _selectedAccount;
  RetraitResponse? _result;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAccounts());
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadAccounts() async {
    final provider = context.read<DepositProvider>();
    final loaded = await provider.loadComptes();
    if (!mounted) return;
    if (loaded && provider.comptes.isNotEmpty) {
      setState(() => _selectedAccount ??= provider.comptes.first.nCompte);
    } else if (!loaded) {
      _showError(provider.errorMessage);
    }
  }

  String? _validateAmount(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Le montant est obligatoire';
    final amount = double.tryParse(text);
    if (amount == null) return 'Saisissez un montant valide';
    if (amount <= 0) return 'Le montant doit être supérieur à zéro';
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) {
      return 'Maximum deux décimales';
    }
    if (amount > 10000) return 'Le montant ne doit pas dépasser 10 000 TND';

    final provider = context.read<DepositProvider>();
    final account = provider.comptes
        .where((item) => item.nCompte == _selectedAccount)
        .firstOrNull;
    if (account != null && amount > account.solde) {
      return 'Solde insuffisant';
    }
    return null;
  }

  bool get _amountIsValid => _validateAmount(_amountController.text) == null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _selectedAccount == null) return;
    final provider = context.read<DepositProvider>();
    final response = await provider.retirer(
      _selectedAccount!,
      double.parse(_amountController.text.trim()),
    );
    if (!mounted) return;
    if (response != null) {
      setState(() => _result = response);
    } else {
      _showError(provider.errorMessage);
    }
  }

  void _showError(String? message) {
    if (message == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _setQuickAmount(int amount) {
    setState(() => _amountController.text = amount.toString());
    _formKey.currentState?.validate();
  }

  Future<void> _showAccountPicker(List<Compte> comptes) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.7,
          ),
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            itemCount: comptes.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final account = comptes[index];
              final isSelected = account.nCompte == _selectedAccount;
              return Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  title: Text(account.typeCompte),
                  subtitle: Text(
                    '${_maskedAccountNumber(account.nCompte)}  ·  '
                    '${account.solde.toStringAsFixed(2)} TND',
                  ),
                  trailing: Icon(
                    isSelected ? Icons.check_circle : Icons.circle_outlined,
                    color: isSelected
                        ? AppColors.darkGreen
                        : AppColors.greyText,
                  ),
                  onTap: () => Navigator.pop(context, account.nCompte),
                ),
              );
            },
          ),
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _selectedAccount = selected);
      _formKey.currentState?.validate();
    }
  }

  String _maskedAccountNumber(String number) {
    final visible = number.length <= 4
        ? number
        : number.substring(number.length - 4);
    return '•• $visible';
  }

  String _formatAmount(double amount) => '${amount.toStringAsFixed(2)} TND';

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year} '
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';

  void _copyValue(String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$label copié')));
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: result == null
          ? AppBar(
              backgroundColor: Colors.transparent,
              title: const Text(
                'Retirer',
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Consumer<DepositProvider>(
              builder: (context, provider, _) =>
                  result == null ? _buildForm(provider) : _buildSuccess(result),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(DepositProvider provider) {
    final account = provider.comptes
        .where((item) => item.nCompte == _selectedAccount)
        .firstOrNull;
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Depuis le compte',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AccountSelectorCard(
                    account: account,
                    showArrow: provider.comptes.length > 1,
                    isLoading: provider.isLoading,
                    onTap: provider.comptes.length > 1
                        ? () => _showAccountPicker(provider.comptes)
                        : null,
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'Montant',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AmountDisplay(
                    controller: _amountController,
                    validator: _validateAmount,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: [50, 100, 200]
                        .map(
                          (amount) => QuickAmountChip(
                            amount: amount,
                            selected:
                                double.tryParse(_amountController.text) ==
                                amount.toDouble(),
                            onTap: () => _setQuickAmount(amount),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Maximum par retrait : 10 000 TND',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.greyText, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.darkGreen,
                disabledBackgroundColor: AppColors.greyText.withValues(
                  alpha: 0.35,
                ),
                shape: const StadiumBorder(),
              ),
              onPressed:
                  !provider.isLoading &&
                      _selectedAccount != null &&
                      _amountIsValid
                  ? _submit
                  : null,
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
                      'Retirer',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccess(RetraitResponse response) {
    final account = context
        .read<DepositProvider>()
        .comptes
        .where((item) => item.nCompte == _selectedAccount)
        .firstOrNull;
    final accountDetails = account == null
        ? 'Compte'
        : '${account.typeCompte}  ·  ${_maskedAccountNumber(account.nCompte)}';

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              children: [
                const SuccessCheck(),
                const SizedBox(height: 22),
                const Text(
                  'Demande de retrait enregistrée',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Présentez le code au distributeur pour retirer les espèces.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.greyText),
                ),
                const SizedBox(height: 8),
                Text(
                  '-${_formatAmount(response.montant)}',
                  style: const TextStyle(
                    color: AppColors.darkGreen,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 28),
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
                      const ReceiptRow(
                        label: 'Statut',
                        value: 'En attente du retrait au distributeur',
                      ),
                      ReceiptRow(
                        label: 'Solde après réservation',
                        value: _formatAmount(response.nouveauSolde),
                        emphasized: true,
                      ),
                      ReceiptRow(
                        label: 'Code distributeur',
                        value: response.codeRetrait,
                        emphasized: true,
                        trailing: IconButton(
                          tooltip: 'Copier le code',
                          onPressed: () =>
                              _copyValue(response.codeRetrait, 'Code'),
                          icon: const Icon(
                            Icons.copy_rounded,
                            color: AppColors.accentGreen,
                          ),
                        ),
                      ),
                      ReceiptRow(
                        label: 'Code valable jusqu’au',
                        value: _formatDate(response.expirationCode),
                      ),
                      ReceiptRow(label: 'Compte', value: accountDetails),
                      ReceiptRow(
                        label: 'Date',
                        value: _formatDate(response.date),
                      ),
                      ReceiptRow(
                        label: 'Référence',
                        value: response.reference,
                        singleLine: true,
                        trailing: IconButton(
                          tooltip: 'Copier la référence',
                          onPressed: () =>
                              _copyValue(response.reference, 'Référence'),
                          icon: const Icon(
                            Icons.copy_rounded,
                            color: AppColors.accentGreen,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Dans ce prototype, saisissez ce code dans l’API du distributeur simulé. '
                  'Un vrai distributeur bancaire nécessite une intégration partenaire.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.greyText, fontSize: 12),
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
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.darkGreen,
                  minimumSize: const Size.fromHeight(54),
                  shape: const StadiumBorder(),
                ),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Retour à l’accueil'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.darkGreen,
                  minimumSize: const Size.fromHeight(52),
                  side: const BorderSide(color: AppColors.darkGreen),
                  shape: const StadiumBorder(),
                ),
                onPressed: () {
                  setState(() {
                    _result = null;
                    _amountController.clear();
                  });
                  _formKey.currentState?.reset();
                  _loadAccounts();
                },
                child: const Text('Effectuer un autre retrait'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
