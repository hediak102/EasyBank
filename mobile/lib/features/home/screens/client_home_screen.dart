import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../account/screens/account_request_screen.dart';
import '../../account/screens/demande_status_screen.dart';
import '../../auth/screens/login_screen.dart';
import '../../notifications/data/notification_model.dart';
import '../../notifications/data/notification_repository.dart';
import '../../notifications/screens/notifications_screen.dart';
import '../../transactions/data/models/compte.dart';
import '../../transactions/providers/deposit_provider.dart';
import '../../transactions/screens/deposit_screen.dart';
import '../../transactions/screens/withdrawal_screen.dart';
import '../../transactions/screens/operations_screen.dart';
import '../../transactions/screens/transfer_screen.dart';

class ClientHomeScreen extends StatefulWidget {
  final String? email;
  final String? password;

  const ClientHomeScreen({super.key, this.email, this.password});

  @override
  State<ClientHomeScreen> createState() => _ClientHomeScreenState();
}

class _ClientHomeScreenState extends State<ClientHomeScreen> {
  bool _balanceVisible = true;
  String? _selectedAccountNumber;
  int _selectedNavigation = 0;
  final _notificationRepository = NotificationRepository();
  int _unreadCount = 0;
  int? _latestUnreadDecisionId;
  int? _dismissedDecisionId;
  bool _showDecisionBanner = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadComptes();
      _loadNotificationSummary();
    });
  }

  Future<void> _loadComptes() async {
    await context.read<DepositProvider>().loadComptes();
  }

  Future<void> _openDeposit() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const DepositScreen()),
    );
    if (updated == true && mounted) {
      await _loadComptes();
      if (!mounted) return;
      await context.read<DepositProvider>().loadOperations();
    }
  }

  Future<void> _openWithdrawal() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const WithdrawalScreen()),
    );
    if (updated == true && mounted) {
      await _loadComptes();
    }
  }

  Future<void> _openTransfer() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => TransferScreen(email: widget.email)),
    );
    if (updated == true && mounted) {
      await _loadComptes();
      if (!mounted) return;
      await context.read<DepositProvider>().loadOperations();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transfert effectué avec succès.')),
      );
    }
  }

  void _logout() {
    context.read<DepositProvider>().clearSession();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _openAccountRequest() async {
    final email = widget.email;
    final password = widget.password;
    if (email == null || password == null) return;

    final submitted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AccountRequestScreen(email: email, password: password),
      ),
    );
    if (submitted == true && mounted) {
      await _openDemandeStatus();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Demande envoyée avec succès.')),
      );
    }
  }

  Future<void> _openDemandeStatus() async {
    final email = widget.email;
    final password = widget.password;
    if (email == null || password == null) return;

    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => DemandeStatusScreen(email: email, password: password),
      ),
    );
    if (mounted) await _loadNotificationSummary();
  }

  Future<void> _openNotifications() async {
    final email = widget.email;
    final password = widget.password;
    if (email == null || password == null) return;

    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationsScreen(email: email, password: password),
      ),
    );
    if (mounted) await _loadNotificationSummary();
  }

  Future<void> _loadNotificationSummary() async {
    final email = widget.email;
    final password = widget.password;
    if (email == null || password == null) return;

    try {
      final unreadCount = await _notificationRepository.getUnreadCount(
        email: email,
        password: password,
      );
      final notifications = await _notificationRepository.getNotifications(
        email: email,
        password: password,
      );
      final decision = notifications
          .where(
            (notification) =>
                !notification.lu && _isDecisionNotification(notification),
          )
          .firstOrNull;

      if (!mounted) return;
      setState(() {
        _unreadCount = unreadCount;
        _latestUnreadDecisionId = decision?.id;
        if (decision == null) {
          _showDecisionBanner = false;
          _dismissedDecisionId = null;
        } else if (_dismissedDecisionId != decision.id) {
          _showDecisionBanner = true;
        }
      });
    } on NotificationRepositoryException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  bool _isDecisionNotification(NotificationModel notification) {
    return notification.type == 'DEMANDE_VALIDEE' ||
        notification.type == 'DEMANDE_REFUSEE';
  }

  void _dismissDecisionBanner() {
    setState(() {
      _dismissedDecisionId = _latestUnreadDecisionId;
      _showDecisionBanner = false;
    });
  }

  void _showAccountDetails(Compte compte) {
    setState(() => _selectedAccountNumber = compte.nCompte);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.greyText.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Détails du compte',
                style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                  color: AppColors.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _AccountDetailRow(
                label: 'Type de compte',
                value: _accountTypeLabel(compte.typeCompte),
              ),
              _AccountDetailRow(
                label: 'Numéro de compte',
                value: compte.nCompte,
              ),
              _AccountDetailRow(
                label: 'Solde disponible',
                value: _formatAmount(compte.solde),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: const Text('Fermer'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String get _clientName {
    final emailName = widget.email?.split('@').first.trim();
    if (emailName == null || emailName.isEmpty) return 'Bienvenue';
    return emailName
        .replaceAll(RegExp(r'[._-]+'), ' ')
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1).toLowerCase())
        .join(' ');
  }

  String _formatAmount(double amount) {
    final parts = amount.toStringAsFixed(2).split('.');
    final grouped = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ' ',
    );
    return '$grouped,${parts[1]} DT';
  }

  String _balanceLabel(Compte? compte) {
    if (compte == null) return 'Solde total disponible';
    final number = compte.nCompte;
    final lastFour = number.length <= 4
        ? number
        : number.substring(number.length - 4);
    return 'Solde du compte ••••$lastFour';
  }

  @override
  Widget build(BuildContext context) {
    final canRequestAccount = widget.email != null && widget.password != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _selectedNavigation,
        children: [
          _buildHomePage(canRequestAccount),
          OperationsScreen(active: _selectedNavigation == 1),
          _buildProfilePage(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedNavigation,
        onDestinationSelected: (index) =>
            setState(() => _selectedNavigation = index),
        backgroundColor: Colors.white,
        indicatorColor: AppColors.lightGreen,
        surfaceTintColor: Colors.transparent,
        height: 72,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Opérations',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  Widget _buildHomePage(bool canRequestAccount) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Consumer<DepositProvider>(
            builder: (context, provider, _) {
              final totalBalance = provider.comptes.fold<double>(
                0,
                (total, compte) => total + compte.solde,
              );
              Compte? selectedAccount;
              for (final compte in provider.comptes) {
                if (compte.nCompte == _selectedAccountNumber) {
                  selectedAccount = compte;
                  break;
                }
              }

              return RefreshIndicator(
                color: AppColors.darkGreen,
                onRefresh: _loadComptes,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  children: [
                    _Header(
                      onRefresh: _loadComptes,
                      onLogout: _logout,
                      onNotifications: _openNotifications,
                      unreadCount: _unreadCount,
                    ),
                    if (_showDecisionBanner) ...[
                      const SizedBox(height: 12),
                      _DecisionBanner(
                        key: ValueKey(
                          'decision-banner-$_latestUnreadDecisionId',
                        ),
                        onView: _openNotifications,
                        onDismiss: _dismissDecisionBanner,
                      ),
                    ],
                    const SizedBox(height: 28),
                    const Text(
                      'Bonjour,',
                      style: TextStyle(color: AppColors.greyText, fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _clientName,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 27,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _BalanceCard(
                      label: _balanceLabel(selectedAccount),
                      amount: selectedAccount != null
                          ? _formatAmount(selectedAccount.solde)
                          : provider.comptes.isEmpty
                          ? '—'
                          : _formatAmount(totalBalance),
                      isVisible: _balanceVisible,
                      isLoading: provider.isLoading && provider.comptes.isEmpty,
                      accountCount: provider.comptes.length,
                      onToggleVisibility: () {
                        setState(() => _balanceVisible = !_balanceVisible);
                      },
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      alignment: WrapAlignment.center,
                      children: [
                        SizedBox(
                          width: 118,
                          child: _QuickAction(
                            icon: Icons.add,
                            label: 'Déposer',
                            onTap: _openDeposit,
                          ),
                        ),
                        SizedBox(
                          width: 118,
                          child: _QuickAction(
                            icon: Icons.send_outlined,
                            label: 'Envoyer',
                            onTap: _openTransfer,
                          ),
                        ),
                        SizedBox(
                          width: 118,
                          child: _QuickAction(
                            icon: Icons.payments_outlined,
                            label: 'Retirer',
                            onTap: _openWithdrawal,
                          ),
                        ),
                        if (canRequestAccount)
                          SizedBox(
                            width: 118,
                            child: _QuickAction(
                              icon: Icons.add_card_outlined,
                              label: 'Nouveau',
                              onTap: _openAccountRequest,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    if (provider.errorMessage != null) ...[
                      _LoadError(
                        message: provider.errorMessage!,
                        onRetry: _loadComptes,
                      ),
                      const SizedBox(height: 18),
                    ],
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Mes comptes',
                            style: TextStyle(
                              color: AppColors.text,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          '${provider.comptes.length}',
                          style: const TextStyle(
                            color: AppColors.accentGreen,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Actualiser les comptes',
                          visualDensity: VisualDensity.compact,
                          onPressed: _loadComptes,
                          icon: const Icon(
                            Icons.refresh,
                            color: AppColors.accentGreen,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (provider.isLoading && provider.comptes.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 36),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.darkGreen,
                          ),
                        ),
                      )
                    else if (provider.errorMessage != null &&
                        provider.comptes.isEmpty)
                      const SizedBox.shrink()
                    else if (provider.comptes.isEmpty)
                      const _EmptyAccounts()
                    else
                      for (final compte in provider.comptes) ...[
                        _AccountCard(
                          compte: compte,
                          isBalanceVisible: _balanceVisible,
                          formatAmount: _formatAmount,
                          onTap: () => _showAccountDetails(compte),
                        ),
                        const SizedBox(height: 10),
                      ],
                    if (canRequestAccount) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _openAccountRequest,
                        icon: const Icon(Icons.add_card_outlined),
                        label: const Text('Demander un nouveau compte'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.darkGreen,
                          side: const BorderSide(color: AppColors.darkGreen),
                          minimumSize: const Size.fromHeight(50),
                          shape: const StadiumBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _openDemandeStatus,
                        icon: const Icon(Icons.track_changes),
                        label: const Text('Suivre ma demande'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.darkGreen,
                          side: const BorderSide(color: AppColors.darkGreen),
                          minimumSize: const Size.fromHeight(50),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildProfilePage() {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              const Text(
                'Profil',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE9EFEB)),
                ),
                child: Column(
                  children: [
                    const CircleAvatar(
                      radius: 34,
                      backgroundColor: AppColors.lightGreen,
                      child: Icon(
                        Icons.person_outline,
                        size: 34,
                        color: AppColors.darkGreen,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _clientName,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.email ?? '',
                      style: const TextStyle(color: AppColors.greyText),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  shape: const StadiumBorder(),
                ),
                child: const Text('Modifier le profil'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onRefresh;
  final VoidCallback onLogout;
  final VoidCallback onNotifications;
  final int unreadCount;

  const _Header({
    required this.onRefresh,
    required this.onLogout,
    required this.onNotifications,
    required this.unreadCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.darkGreen,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(
            Icons.account_balance,
            color: Colors.white,
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        const Text(
          'EasyBank',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const Spacer(),
        IconButton(
          tooltip: 'Actualiser les comptes',
          onPressed: onRefresh,
          icon: const Icon(Icons.refresh, color: AppColors.text),
        ),
        IconButton(
          tooltip: 'Notifications',
          onPressed: onNotifications,
          icon: Badge(
            isLabelVisible: unreadCount > 0,
            backgroundColor: AppColors.error,
            label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
            child: const Icon(
              Icons.notifications_outlined,
              color: AppColors.text,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Se déconnecter',
          onPressed: onLogout,
          icon: const Icon(Icons.logout, color: AppColors.text),
        ),
      ],
    );
  }
}

class _DecisionBanner extends StatelessWidget {
  final VoidCallback onView;
  final VoidCallback onDismiss;

  const _DecisionBanner({
    super.key,
    required this.onView,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: key ?? const ValueKey('decision-notification-banner'),
      direction: DismissDirection.horizontal,
      onDismissed: (_) => onDismiss(),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        decoration: BoxDecoration(
          color: AppColors.lightGreen,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.notifications_active_outlined,
              color: AppColors.darkGreen,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Nouvelle décision sur votre demande de compte',
                style: TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(onPressed: onView, child: const Text('Voir')),
          ],
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final String label;
  final String amount;
  final bool isVisible;
  final bool isLoading;
  final int accountCount;
  final VoidCallback onToggleVisibility;

  const _BalanceCard({
    required this.label,
    required this.amount,
    required this.isVisible,
    required this.isLoading,
    required this.accountCount,
    required this.onToggleVisibility,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 17, 18, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0B5C45), AppColors.darkGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadowStrong,
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
              IconButton(
                tooltip: isVisible ? 'Masquer le solde' : 'Afficher le solde',
                onPressed: onToggleVisibility,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  isVisible
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          if (isLoading)
            const SizedBox(
              height: 39,
              child: Align(
                alignment: Alignment.centerLeft,
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
              ),
            )
          else
            Text(
              isVisible ? amount : '••••••••',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 29,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              ),
            ),
          const SizedBox(height: 15),
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white70,
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                '$accountCount ${accountCount == 1 ? 'compte' : 'comptes'}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const Spacer(),
              const Icon(
                Icons.check_circle_outline,
                color: Colors.white70,
                size: 14,
              ),
              const SizedBox(width: 5),
              const Text(
                'Actif',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 5),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: AppColors.accentGreen),
              ),
              const SizedBox(height: 7),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  final Compte compte;
  final bool isBalanceVisible;
  final String Function(double) formatAmount;
  final VoidCallback onTap;

  const _AccountCard({
    required this.compte,
    required this.isBalanceVisible,
    required this.formatAmount,
    required this.onTap,
  });

  String get _maskedNumber {
    final visibleDigits = compte.nCompte.length <= 4
        ? compte.nCompte
        : compte.nCompte.substring(compte.nCompte.length - 4);
    return '•• $visibleDigits';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0.5,
      shadowColor: AppColors.cardShadow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.account_balance_outlined,
                  color: AppColors.darkGreen,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _accountTypeLabel(compte.typeCompte),
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _maskedNumber,
                      style: const TextStyle(
                        color: AppColors.greyText,
                        fontSize: 12,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                isBalanceVisible ? formatAmount(compte.solde) : '••••••',
                style: const TextStyle(
                  color: AppColors.darkGreen,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _AccountDetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.greyText),
            ),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _accountTypeLabel(String typeCompte) => switch (typeCompte) {
  'COURANT' => 'Compte courant',
  'EPARGNE' => 'Compte épargne',
  _ => typeCompte,
};

class _LoadError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _LoadError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: TextStyle(color: Colors.red.shade900)),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyAccounts extends StatelessWidget {
  const _EmptyAccounts();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            size: 48,
            color: AppColors.greyText,
          ),
          SizedBox(height: 12),
          Text(
            'Aucun compte disponible pour le moment.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.greyText),
          ),
        ],
      ),
    );
  }
}
