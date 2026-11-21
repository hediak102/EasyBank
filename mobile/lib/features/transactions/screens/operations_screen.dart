import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_colors.dart';
import '../data/models/compte.dart';
import '../data/models/operation_historique.dart';
import '../providers/deposit_provider.dart';

class OperationsScreen extends StatefulWidget {
  final bool active;

  const OperationsScreen({super.key, this.active = false});

  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen> {
  String? _type;
  String? _nCompte;
  DateTime? _dateDebut;
  DateTime? _dateFin;
  String _selectedTab = 'Tout';
  String _selectedPeriod = 'Toutes les dates';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  @override
  void didUpdateWidget(covariant OperationsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() {
    return context.read<DepositProvider>().loadOperations(
      nCompte: _nCompte,
      type: _type,
      dateDebut: _dateDebut,
      dateFin: _dateFin,
    );
  }

  Future<void> _openFilters() async {
    final provider = context.read<DepositProvider>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _OperationFilters(
        accounts: provider.comptes,
        type: _type,
        nCompte: _nCompte,
        dateDebut: _dateDebut,
        dateFin: _dateFin,
        onApply: (type, nCompte, dateDebut, dateFin) {
          setState(() {
            _type = type;
            _nCompte = nCompte;
            _dateDebut = dateDebut;
            _dateFin = dateFin;
          });
          Navigator.pop(sheetContext);
          _load();
        },
      ),
    );
  }

  bool get _hasFilters =>
      _type != null ||
      _nCompte != null ||
      _dateDebut != null ||
      _dateFin != null;

  String get _dateLabel {
    if (_selectedPeriod == 'Date choisie' && _dateDebut != null) {
      return _shortDate(_dateDebut!);
    }
    return _selectedPeriod;
  }

  Future<void> _resetFilters() async {
    setState(() {
      _type = null;
      _nCompte = null;
      _dateDebut = null;
      _dateFin = null;
      _selectedTab = 'Tout';
      _selectedPeriod = 'Toutes les dates';
    });
    await _load();
  }

  Future<void> _applyPeriod(String period) async {
    final now = DateTime.now();
    setState(() {
      _selectedPeriod = period;
      if (period == 'Toutes les dates') {
        _dateDebut = null;
        _dateFin = null;
      } else if (period == 'Aujourd’hui') {
        _dateDebut = DateTime(now.year, now.month, now.day);
        _dateFin = _dateDebut;
      } else if (period == '7 derniers jours') {
        _dateDebut = now.subtract(const Duration(days: 6));
        _dateFin = now;
      } else if (period == '30 derniers jours') {
        _dateDebut = now.subtract(const Duration(days: 29));
        _dateFin = now;
      }
    });

    if (period == 'Choisir une date') {
      final selected = await showDatePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: now,
        initialDate: _dateDebut ?? now,
      );
      if (selected == null) {
        setState(() => _selectedPeriod = 'Toutes les dates');
        return;
      }
      setState(() {
        _selectedPeriod = 'Date choisie';
        _dateDebut = selected;
        _dateFin = selected;
      });
    }
    await _load();
  }

  List<OperationHistorique> _visibleOperations(
    List<OperationHistorique> operations,
    Set<String> ownAccounts,
  ) {
    final query = _searchController.text.trim().toLowerCase();
    return operations.where((operation) {
      final tabMatch = switch (_selectedTab) {
        'Entrées' =>
          operation.type == 'DEPOT' ||
              (operation.type == 'TRANSFERT' &&
                  operation.compteDestination != null &&
                  ownAccounts.contains(operation.compteDestination)),
        'Sorties' =>
          operation.type == 'RETRAIT' ||
              (operation.type == 'TRANSFERT' &&
                  operation.compteSource != null &&
                  ownAccounts.contains(operation.compteSource)),
        _ => true,
      };
      if (!tabMatch) return false;
      if (query.isEmpty) return true;
      return '${operation.reference} ${operation.motif} ${operation.type}'
          .toLowerCase()
          .contains(query);
    }).toList();
  }

  Future<void> _shareOperations(List<OperationHistorique> operations) async {
    final ownAccounts = context
        .read<DepositProvider>()
        .comptes
        .map((account) => account.nCompte)
        .toSet();
    final visible = _visibleOperations(operations, ownAccounts);
    if (visible.isEmpty) return;
    final text = visible
        .map((operation) {
          final isIncome =
              operation.type == 'DEPOT' ||
              (operation.type == 'TRANSFERT' &&
                  operation.compteDestination != null &&
                  ownAccounts.contains(operation.compteDestination));
          final sign = isIncome ? '+' : '-';
          final amount =
              '${sign}${operation.montant.toStringAsFixed(2).replaceAll('.', ',')} DT';
          return '${operation.type} | $amount | ${operation.date} | ${operation.reference}';
        })
        .join('\n');
    await SharePlus.instance.share(
      ShareParams(text: 'Historique EasyBank\n$text'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Consumer<DepositProvider>(
              builder: (context, provider, _) {
                final visibleOperations = _visibleOperations(
                  provider.operations,
                  provider.comptes.map((account) => account.nCompte).toSet(),
                );
                return RefreshIndicator(
                  color: AppColors.darkGreen,
                  onRefresh: _load,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Opérations',
                                  style: TextStyle(
                                    color: AppColors.text,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Partager les opérations',
                                onPressed: () =>
                                    _shareOperations(provider.operations),
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppColors.darkGreen,
                                ),
                                icon: const Icon(Icons.file_download_outlined),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                        sliver: SliverToBoxAdapter(
                          child: TextField(
                            controller: _searchController,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: 'Rechercher une opération',
                              prefixIcon: const Icon(
                                Icons.search,
                                color: AppColors.greyText,
                              ),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                        sliver: SliverToBoxAdapter(
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE9EFEB),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                for (final tab in const [
                                  'Tout',
                                  'Entrées',
                                  'Sorties',
                                ])
                                  Expanded(
                                    child: InkWell(
                                      onTap: () =>
                                          setState(() => _selectedTab = tab),
                                      borderRadius: BorderRadius.circular(10),
                                      child: Container(
                                        height: 36,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: _selectedTab == tab
                                              ? AppColors.accentGreen
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Text(
                                          tab,
                                          style: TextStyle(
                                            color: _selectedTab == tab
                                                ? Colors.white
                                                : AppColors.greyText,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            children: [
                              PopupMenuButton<String>(
                                onSelected: (value) {
                                  setState(() {
                                    _nCompte = value == 'Tous les comptes'
                                        ? null
                                        : value;
                                  });
                                  _load();
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                    value: 'Tous les comptes',
                                    child: Text('Tous les comptes'),
                                  ),
                                  ...provider.comptes.map(
                                    (account) => PopupMenuItem(
                                      value: account.nCompte,
                                      child: Text(
                                        '${account.typeCompte} •••• ${account.nCompte.substring(account.nCompte.length - 4)}',
                                      ),
                                    ),
                                  ),
                                ],
                                child: Container(
                                  constraints: const BoxConstraints(
                                    maxWidth: 190,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppColors.lightGreen,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.account_balance_wallet_outlined,
                                        size: 16,
                                        color: AppColors.darkGreen,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          _nCompte == null
                                              ? 'Tous les comptes'
                                              : '•••• ${_nCompte!.substring(_nCompte!.length - 4)}',
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppColors.darkGreen,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.keyboard_arrow_down,
                                        size: 18,
                                        color: AppColors.darkGreen,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const Spacer(),
                              PopupMenuButton<String>(
                                onSelected: _applyPeriod,
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'Toutes les dates',
                                    child: Text('Toutes les dates'),
                                  ),
                                  PopupMenuItem(
                                    value: 'Aujourd’hui',
                                    child: Text('Aujourd’hui'),
                                  ),
                                  PopupMenuItem(
                                    value: '7 derniers jours',
                                    child: Text('7 derniers jours'),
                                  ),
                                  PopupMenuItem(
                                    value: '30 derniers jours',
                                    child: Text('30 derniers jours'),
                                  ),
                                  PopupMenuItem(
                                    value: 'Choisir une date',
                                    child: Text('Choisir une date'),
                                  ),
                                ],
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppColors.lightGreen,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.calendar_month_outlined,
                                        size: 16,
                                        color: AppColors.darkGreen,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        _dateLabel,
                                        style: const TextStyle(
                                          color: AppColors.darkGreen,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.keyboard_arrow_down,
                                        size: 18,
                                        color: AppColors.darkGreen,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (provider.isLoading)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: CircularProgressIndicator(
                              color: AppColors.darkGreen,
                            ),
                          ),
                        )
                      else if (provider.errorMessage != null &&
                          provider.operations.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: _OperationEmpty(
                            icon: Icons.wifi_off_outlined,
                            title: 'Impossible de charger',
                            message: provider.errorMessage!,
                            actionLabel: 'Réessayer',
                            onAction: _load,
                          ),
                        )
                      else if (visibleOperations.isEmpty)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: _OperationEmpty(
                            icon: Icons.receipt_long_outlined,
                            title: 'Aucune opération',
                            message: 'Les opérations correspondant à vos filtres apparaîtront ici.',
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              final operation = visibleOperations[index];
                              final showHeader =
                                  index == 0 ||
                                  !_sameDay(
                                    operation.date,
                                    visibleOperations[index - 1].date,
                                  );
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (showHeader) ...[
                                    if (index > 0) const SizedBox(height: 14),
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        top: 8,
                                        bottom: 8,
                                      ),
                                      child: Text(
                                        _dateHeader(operation.date),
                                        style: const TextStyle(
                                          color: AppColors.greyText,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                  _OperationCard(
                                    operation: operation,
                                    ownAccounts: provider.comptes
                                        .map((account) => account.nCompte)
                                        .toSet(),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                              );
                            }, childCount: visibleOperations.length),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _dateHeader(DateTime date) {
    final now = DateTime.now();
    if (_sameDay(date, now)) return 'Aujourd’hui';
    final yesterday = now.subtract(const Duration(days: 1));
    if (_sameDay(date, yesterday)) return 'Hier';
    const months = [
      'janvier',
      'février',
      'mars',
      'avril',
      'mai',
      'juin',
      'juillet',
      'août',
      'septembre',
      'octobre',
      'novembre',
      'décembre',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _dateRangeLabel() {
    if (_dateDebut != null && _dateFin != null) {
      return '${_shortDate(_dateDebut!)} - ${_shortDate(_dateFin!)}';
    }
    if (_dateDebut != null) return 'Depuis ${_shortDate(_dateDebut!)}';
    return 'Jusqu’au ${_shortDate(_dateFin!)}';
  }

  String _shortDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';

  String _typeLabel(String type) => switch (type) {
    'DEPOT' => 'Dépôts',
    'TRANSFERT' => 'Virements',
    'RETRAIT' => 'Retraits',
    _ => type,
  };
}

class _FilterChip extends StatelessWidget {
  final String label;

  const _FilterChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.accentGreen.withValues(alpha: 0.25),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.darkGreen,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _OperationCard extends StatelessWidget {
  final OperationHistorique operation;
  final Set<String> ownAccounts;

  const _OperationCard({required this.operation, required this.ownAccounts});

  @override
  Widget build(BuildContext context) {
    final isDepot = operation.type == 'DEPOT';
    final isTransfer = operation.type == 'TRANSFERT';
    final isReceivedTransfer =
        isTransfer &&
        operation.compteDestination != null &&
        ownAccounts.contains(operation.compteDestination);
    final isSentTransfer =
        isTransfer &&
        operation.compteSource != null &&
        ownAccounts.contains(operation.compteSource);
    final isIncome = isDepot || isReceivedTransfer;

    final color = isDepot
        ? AppColors.accentGreen
        : isReceivedTransfer
        ? const Color(0xFF315F9E)
        : isSentTransfer
        ? const Color(0xFF315F9E)
        : const Color(0xFFC18335);
    final icon = isDepot
        ? Icons.add
        : isSentTransfer
        ? Icons.arrow_upward
        : isReceivedTransfer
        ? Icons.arrow_downward
        : Icons.remove;
    final signedAmount =
        '${isIncome ? '+' : '-'}${operation.montant.toStringAsFixed(2).replaceAll('.', ',')} DT';

    final accountLabel = isDepot
        ? null
        : isSentTransfer
        ? (operation.compteDestination == null
              ? 'À un compte EasyBank'
              : 'À •••• ${operation.compteDestination!.substring(operation.compteDestination!.length - 4)}')
        : isReceivedTransfer
        ? (operation.compteSource == null
              ? 'De EasyBank'
              : 'De •••• ${operation.compteSource!.substring(operation.compteSource!.length - 4)}')
        : null;

    final operationTitle = isDepot
        ? 'Dépôt'
        : isReceivedTransfer
        ? 'Virement reçu'
        : isSentTransfer
        ? (operation.motif.isEmpty ? 'Virement envoyé' : operation.motif)
        : 'Retrait';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0F3F1)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  operationTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                if (accountLabel != null)
                  Text(
                    accountLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.greyText,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                signedAmount,
                style: TextStyle(
                  color: isIncome ? AppColors.accentGreen : AppColors.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${operation.date.hour.toString().padLeft(2, '0')}:'
                '${operation.date.minute.toString().padLeft(2, '0')}',
                style: const TextStyle(color: AppColors.greyText, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OperationFilters extends StatefulWidget {
  final List<Compte> accounts;
  final String? type;
  final String? nCompte;
  final DateTime? dateDebut;
  final DateTime? dateFin;
  final void Function(
    String? type,
    String? nCompte,
    DateTime? dateDebut,
    DateTime? dateFin,
  )
  onApply;

  const _OperationFilters({
    required this.accounts,
    required this.type,
    required this.nCompte,
    required this.dateDebut,
    required this.dateFin,
    required this.onApply,
  });

  @override
  State<_OperationFilters> createState() => _OperationFiltersState();
}

class _OperationFiltersState extends State<_OperationFilters> {
  late String? _type = widget.type;
  late String? _nCompte = widget.nCompte;
  late DateTime? _dateDebut = widget.dateDebut;
  late DateTime? _dateFin = widget.dateFin;

  Future<void> _pickDateRange() async {
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _dateDebut == null || _dateFin == null
          ? null
          : DateTimeRange(start: _dateDebut!, end: _dateFin!),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.darkGreen,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: AppColors.text,
          ),
        ),
        child: child!,
      ),
    );
    if (selected == null) return;
    setState(() {
      _dateDebut = selected.start;
      _dateFin = selected.end;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 12,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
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
              const SizedBox(height: 18),
              const Text(
                'Filtrer les opérations',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Type d’opération',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'DEPOT', child: Text('Dépôts')),
                  DropdownMenuItem(
                    value: 'TRANSFERT',
                    child: Text('Virements'),
                  ),
                  DropdownMenuItem(value: 'RETRAIT', child: Text('Retraits')),
                ],
                onChanged: (value) => setState(() => _type = value),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _nCompte,
                decoration: const InputDecoration(
                  labelText: 'Compte',
                  border: OutlineInputBorder(),
                ),
                items: widget.accounts
                    .map(
                      (account) => DropdownMenuItem(
                        value: account.nCompte,
                        child: Text(
                          '${account.typeCompte} •••• ${account.nCompte.substring(account.nCompte.length - 4)}',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _nCompte = value),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pickDateRange,
                icon: const Icon(Icons.calendar_month_outlined),
                label: Text(
                  _dateDebut == null
                      ? 'Choisir une période'
                      : '${_dateDebut!.day}/${_dateDebut!.month}/${_dateDebut!.year}'
                            ' - '
                            '${_dateFin?.day}/${_dateFin?.month}/${_dateFin?.year}',
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() {
                        _type = null;
                        _nCompte = null;
                        _dateDebut = null;
                        _dateFin = null;
                      }),
                      child: const Text('Effacer'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () =>
                          widget.onApply(_type, _nCompte, _dateDebut, _dateFin),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.darkGreen,
                      ),
                      child: const Text('Appliquer'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OperationEmpty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final Future<void> Function()? onAction;

  const _OperationEmpty({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.greyText, size: 42),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.greyText),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: onAction == null ? null : () => onAction!(),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
