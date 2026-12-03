import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../data/models/compte.dart';
import '../data/models/depot_response.dart';
import '../providers/deposit_provider.dart';
import '../widgets/account_selector_card.dart';
import '../widgets/amount_display.dart';
import '../widgets/quick_amount_chip.dart';
import '../widgets/receipt_row.dart';
import '../widgets/success_check.dart';

class DepositScreen extends StatefulWidget {
  const DepositScreen({super.key});

  @override
  State<DepositScreen> createState() => _DepositScreenState();
}

class _DepositScreenState extends State<DepositScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  String? _selectedAccount;
  DepotResponse? _result;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadComptes());
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadComptes() async {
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
    if (text.isEmpty) return 'Amount is required';
    final amount = double.tryParse(text);
    if (amount == null) return 'Enter a valid amount';
    if (amount <= 0) return 'Amount must be greater than 0';
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text)) {
      return 'Use at most 2 decimal places';
    }
    if (amount > 10000) return 'Amount cannot exceed 10000 TND';
    return null;
  }

  bool get _amountIsValid => _validateAmount(_amountController.text) == null;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _selectedAccount == null) return;
    final provider = context.read<DepositProvider>();
    final response = await provider.deposer(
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
    final selectedAccount = await showModalBottomSheet<String>(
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.greyText.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Select account',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.text,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: comptes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final account = comptes[index];
                    final selected = account.nCompte == _selectedAccount;
                    return Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        title: Text(
                          account.typeCompte,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${_maskedAccountNumber(account.nCompte)}  ·  '
                          '${_formatAmount(account.solde)}',
                          style: const TextStyle(color: AppColors.greyText),
                        ),
                        trailing: selected
                            ? const Icon(
                                Icons.check_circle,
                                color: AppColors.darkGreen,
                              )
                            : const Icon(
                                Icons.circle_outlined,
                                color: AppColors.greyText,
                              ),
                        onTap: () => Navigator.pop(context, account.nCompte),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selectedAccount != null && mounted) {
      setState(() => _selectedAccount = selectedAccount);
    }
  }

  String _maskedAccountNumber(String number) {
    final visibleDigits = number.length <= 4
        ? number
        : number.substring(number.length - 4);
    return '•• $visibleDigits';
  }

  String _formatAmount(double amount) => '${amount.toStringAsFixed(2)} TND';

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final day = date.day.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day ${months[date.month - 1]} ${date.year}, $hour:$minute';
  }

  String _shortReference(String reference) {
    const prefix = 'TRX-';
    final suffix = reference.startsWith(prefix)
        ? reference.substring(prefix.length)
        : reference;
    final visible = suffix.length > 8 ? suffix.substring(0, 8) : suffix;
    return '$prefix$visible…';
  }

  void _copyReference(String reference) {
    Clipboard.setData(ClipboardData(text: reference));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Reference copied')));
  }

  void _makeAnotherDeposit() {
    setState(() {
      _result = null;
      _amountController.clear();
    });
    _formKey.currentState?.reset();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: result == null
          ? AppBar(
              backgroundColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              title: const Text(
                'Deposit',
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: AppColors.text),
                onPressed: () => Navigator.pop(context),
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
    final selectedAccount = provider.comptes
        .where((account) => account.nCompte == _selectedAccount)
        .firstOrNull;
    final canChooseAccount = provider.comptes.length > 1;
    final enteredAmount = double.tryParse(_amountController.text);

    return Column(
      children: [
        Expanded(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            builder: (context, animation, child) => Opacity(
              opacity: animation,
              child: Transform.translate(
                offset: Offset(0, 12 * (1 - animation)),
                child: child,
              ),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _SectionHeading('From account'),
                    const SizedBox(height: 12),
                    AccountSelectorCard(
                      account: selectedAccount,
                      showArrow: canChooseAccount,
                      isLoading: provider.isLoading,
                      onTap: canChooseAccount && !provider.isLoading
                          ? () => _showAccountPicker(provider.comptes)
                          : null,
                    ),
                    const SizedBox(height: 30),
                    const _SectionHeading('Amount'),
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
                              selected: enteredAmount == amount.toDouble(),
                              onTap: () => _setQuickAmount(amount),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Maximum per deposit: 10,000 TND',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.greyText, fontSize: 12),
                    ),
                  ],
                ),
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
                foregroundColor: Colors.white,
                disabledForegroundColor: AppColors.greyText,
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
                      'Deposit',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccess(DepotResponse response) {
    final account = context
        .read<DepositProvider>()
        .comptes
        .where((item) => item.nCompte == _selectedAccount)
        .firstOrNull;
    final accountDetails = account == null
        ? 'Account'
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
                  'Dépôt effectué avec succès',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '+${_formatAmount(response.montant)}',
                  textAlign: TextAlign.center,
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
                      ReceiptRow(
                        label: 'New balance',
                        value: _formatAmount(response.nouveauSolde),
                        emphasized: true,
                      ),
                      ReceiptRow(label: 'Account', value: accountDetails),
                      ReceiptRow(
                        label: 'Date',
                        value: _formatDate(response.date),
                      ),
                      ReceiptRow(
                        label: 'Reference',
                        value: _shortReference(response.reference),
                        singleLine: true,
                        trailing: IconButton(
                          tooltip: 'Copy reference',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _copyReference(response.reference),
                          icon: const Icon(
                            Icons.copy_rounded,
                            color: AppColors.accentGreen,
                            size: 19,
                          ),
                        ),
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
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text(
                    'Back to home',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 52,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.darkGreen,
                    side: const BorderSide(color: AppColors.darkGreen),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _makeAnotherDeposit,
                  child: const Text('Make another deposit'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;

  const _SectionHeading(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.text,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}
