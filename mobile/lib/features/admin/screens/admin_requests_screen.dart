import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../auth/screens/login_screen.dart';
import '../../transactions/providers/deposit_provider.dart';
import '../data/admin_request.dart';
import '../data/admin_request_api.dart';

class AdminRequestsScreen extends StatefulWidget {
  final String identifier;
  final String password;

  const AdminRequestsScreen({
    super.key,
    required this.identifier,
    required this.password,
  });

  @override
  State<AdminRequestsScreen> createState() => _AdminRequestsScreenState();
}

class _AdminRequestsScreenState extends State<AdminRequestsScreen> {
  late final AdminRequestApi _api = AdminRequestApi(
    identifier: widget.identifier,
    password: widget.password,
  );
  List<AdminRequest> _requests = [];
  bool _loading = true;
  String? _error;
  String _filter = 'Toutes';

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final requests = await _api.loadRequests();
      if (!mounted) return;
      setState(() {
        _requests = requests;
        _loading = false;
      });
    } on TimeoutException {
      _setLoadError('Le serveur met trop de temps à répondre.');
    } on AdminRequestException catch (error) {
      _setLoadError(error.message);
    } on Exception {
      _setLoadError(
        'Impossible de charger les demandes. Vérifiez la connexion.',
      );
    }
  }

  void _setLoadError(String message) {
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = message;
    });
  }

  void _logout() {
    context.read<DepositProvider>().clearSession();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _openRequest(AdminRequest request) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AdminRequestDetailScreen(request: request, api: _api),
      ),
    );
    if (updated == true && mounted) await _loadRequests();
  }

  @override
  Widget build(BuildContext context) {
    final pending = _requests
        .where((request) => request.statut == 'EN_ATTENTE')
        .length;
    final filteredRequests = _requests.where((request) {
      if (_filter == 'En attente') return request.statut == 'EN_ATTENTE';
      if (_filter == 'Traitées') return request.statut != 'EN_ATTENTE';
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: RefreshIndicator(
              color: AppColors.darkGreen,
              onRefresh: _loadRequests,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.darkGreen,
                          borderRadius: BorderRadius.circular(11),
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
                      const _AdminBadge(),
                      IconButton(
                        tooltip: 'Actualiser les demandes',
                        onPressed: _loading ? null : _loadRequests,
                        icon: const Icon(Icons.refresh, color: AppColors.text),
                      ),
                      IconButton(
                        tooltip: 'Se déconnecter',
                        onPressed: _logout,
                        icon: const Icon(Icons.logout, color: AppColors.text),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Espace administrateur',
                    style: TextStyle(color: AppColors.greyText, fontSize: 14),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Demandes de compte',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Consultez les dossiers et examinez chaque demande.',
                    style: TextStyle(color: AppColors.greyText, height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  _PendingSummary(count: pending),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Liste des demandes',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      DropdownButton<String>(
                        value: _filter,
                        underline: const SizedBox.shrink(),
                        items: const [
                          DropdownMenuItem(
                            value: 'Toutes',
                            child: Text('Toutes'),
                          ),
                          DropdownMenuItem(
                            value: 'En attente',
                            child: Text('En attente'),
                          ),
                          DropdownMenuItem(
                            value: 'Traitées',
                            child: Text('Traitées'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => _filter = value);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_loading && _requests.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 42),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.darkGreen,
                        ),
                      ),
                    )
                  else if (_error != null && _requests.isEmpty)
                    _LoadError(message: _error!, onRetry: _loadRequests)
                  else if (filteredRequests.isEmpty)
                    const _EmptyRequests()
                  else
                    for (final request in filteredRequests) ...[
                      _RequestCard(
                        request: request,
                        onTap: () => _openRequest(request),
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminRequestDetailScreen extends StatefulWidget {
  final AdminRequest request;
  final AdminRequestApi api;

  const AdminRequestDetailScreen({
    super.key,
    required this.request,
    required this.api,
  });

  @override
  State<AdminRequestDetailScreen> createState() =>
      _AdminRequestDetailScreenState();
}

class _AdminRequestDetailScreenState extends State<AdminRequestDetailScreen> {
  bool _processing = false;
  String? _error;

  Future<void> _decide({required bool approve}) async {
    final action = approve ? 'approuver et ouvrir le compte' : 'refuser';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          approve ? 'Approuver la demande ?' : 'Refuser la demande ?',
        ),
        content: Text('Confirmez-vous cette action : $action ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: approve ? AppColors.darkGreen : AppColors.error,
            ),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _processing = true;
      _error = null;
    });
    try {
      await widget.api.decide(widget.request.id, approve: approve);
      if (mounted) Navigator.of(context).pop(true);
    } on TimeoutException {
      if (mounted) {
        setState(() {
          _processing = false;
          _error = 'Le serveur met trop de temps à répondre.';
        });
      }
    } on AdminRequestException catch (error) {
      if (mounted) {
        setState(() {
          _processing = false;
          _error = error.message;
        });
      }
    } on Exception {
      if (mounted) {
        setState(() {
          _processing = false;
          _error = 'Impossible de traiter la demande. Réessayez.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text(
          'Examiner la demande',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: _AdminBadge()),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.lightGreen,
                      child: Text(
                        _initials(request),
                        style: const TextStyle(
                          color: AppColors.accentGreen,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${request.prenom} ${request.nom}',
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Demande #EB-${request.id.toString().padLeft(4, '0')}',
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
                const SizedBox(height: 14),
                Row(
                  children: [
                    _StatusBadge(status: request.statut),
                    const Spacer(),
                    Text(
                      _formatDateTime(request.dateCreation),
                      style: const TextStyle(
                        color: AppColors.greyText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _InformationCard(request: request),
                const SizedBox(height: 12),
                _DocumentCard(request: request, api: widget.api),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.lightGreen,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.accentGreen,
                        size: 18,
                      ),
                      SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'L’approbation ouvre le compte et active les services. Un refus bloque l’accès et informe le client du motif.',
                          style: TextStyle(
                            color: AppColors.darkGreen,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: AppColors.error)),
                ],
                const SizedBox(height: 12),
                if (request.statut == 'EN_ATTENTE') ...[
                  FilledButton.icon(
                    onPressed: _processing
                        ? null
                        : () => _decide(approve: true),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accentGreen,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: _processing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check),
                    label: const Text('Approuver et ouvrir le compte'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _processing
                        ? null
                        : () => _decide(approve: false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      minimumSize: const Size.fromHeight(50),
                      side: BorderSide(color: Colors.grey.shade300),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text('Refuser la demande'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InformationCard extends StatelessWidget {
  final AdminRequest request;

  const _InformationCard({required this.request});

  @override
  Widget build(BuildContext context) {
    return _DetailCard(
      title: 'Informations du demandeur',
      child: Column(
        children: [
          _InfoLine(
            label: 'Date de naissance',
            value: request.dateNaissance == null
                ? '—'
                : _formatDate(request.dateNaissance!),
          ),
          _InfoLine(label: 'Adresse e-mail', value: request.email),
          _InfoLine(label: 'Téléphone', value: request.telephone),
          _InfoLine(label: 'Adresse du domicile', value: request.adresse),
          const Divider(height: 18),
          _InfoLine(
            label: 'Compte demandé',
            value: _accountType(request.typeCompte),
            emphasize: true,
          ),
        ],
      ),
    );
  }
}

class _DocumentCard extends StatelessWidget {
  final AdminRequest request;
  final AdminRequestApi api;

  const _DocumentCard({required this.request, required this.api});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => _DocumentPreviewScreen(request: request, api: api),
          ),
        ),
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Icon(
                Icons.file_present_outlined,
                color: AppColors.accentGreen,
                size: 23,
              ),
              const SizedBox(width: 11),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pièce d’identité jointe',
                      style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Document CIN • Appuyer pour consulter',
                      style: TextStyle(color: AppColors.greyText, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const Text(
                'Voir',
                style: TextStyle(
                  color: AppColors.accentGreen,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DocumentPreviewScreen extends StatelessWidget {
  final AdminRequest request;
  final AdminRequestApi api;

  const _DocumentPreviewScreen({required this.request, required this.api});

  @override
  Widget build(BuildContext context) {
    final authorization = base64Encode(
      utf8.encode('${api.identifier}:${api.password}'),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Pièce d’identité')),
      backgroundColor: Colors.black,
      body: Center(
        child: InteractiveViewer(
          child: Image.network(
            api.documentUri(request.id).toString(),
            headers: {'Authorization': 'Basic $authorization'},
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Impossible de charger le document.',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _DetailCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE9EFEB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const Divider(height: 20),
          child,
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasize;

  const _InfoLine({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.greyText, fontSize: 11),
          ),
          const SizedBox(height: 2),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: AppColors.text,
                fontSize: 12,
                fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminBadge extends StatelessWidget {
  const _AdminBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'ADMIN',
        style: TextStyle(
          color: AppColors.accentGreen,
          fontWeight: FontWeight.w700,
          fontSize: 10,
        ),
      ),
    );
  }
}

class _PendingSummary extends StatelessWidget {
  final int count;

  const _PendingSummary({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0B5C45), AppColors.darkGreen],
        ),
        borderRadius: BorderRadius.circular(19),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.pending_actions, color: Colors.white),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'À examiner',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                SizedBox(height: 2),
                Text(
                  'Demandes en attente',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$count',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 26,
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final AdminRequest request;
  final VoidCallback onTap;

  const _RequestCard({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor: AppColors.lightGreen,
                child: Text(
                  _initials(request),
                  style: const TextStyle(
                    color: AppColors.accentGreen,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${request.prenom} ${request.nom}',
                      style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_accountType(request.typeCompte)} · ${_formatDate(request.dateCreation)}',
                      style: const TextStyle(
                        color: AppColors.greyText,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 7),
                    _StatusBadge(status: request.statut),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.greyText),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final pending = status == 'EN_ATTENTE';
    final approved = status == 'VALIDEE';
    final label = switch (status) {
      'EN_ATTENTE' => 'À examiner',
      'VALIDEE' => 'Validée',
      'REFUSEE' => 'Refusée',
      _ => status,
    };
    final color = pending
        ? const Color(0xFFAA7821)
        : approved
        ? AppColors.accentGreen
        : AppColors.error;
    final background = pending
        ? const Color(0xFFFFF3D9)
        : approved
        ? AppColors.lightGreen
        : const Color(0xFFFCE9E7);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _LoadError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 26),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 42,
            color: AppColors.greyText,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.greyText),
          ),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}

class _EmptyRequests extends StatelessWidget {
  const _EmptyRequests();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined, size: 46, color: AppColors.greyText),
          SizedBox(height: 10),
          Text(
            'Aucune demande dans cette catégorie.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.greyText),
          ),
        ],
      ),
    );
  }
}

String _initials(AdminRequest request) {
  final first = request.prenom.isNotEmpty ? request.prenom[0] : '';
  final last = request.nom.isNotEmpty ? request.nom[0] : '';
  return '$first$last'.toUpperCase();
}

String _accountType(String type) => switch (type) {
  'COURANT' => 'Compte courant DT',
  'EPARGNE' => 'Compte épargne DT',
  _ => type,
};

String _formatDate(DateTime date) {
  const months = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String _formatDateTime(DateTime date) =>
    '${_formatDate(date)}, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
