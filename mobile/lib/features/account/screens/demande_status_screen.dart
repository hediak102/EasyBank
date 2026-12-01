import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../data/account_repository.dart';
import '../data/demande_compte_model.dart';
import 'account_request_screen.dart';

class DemandeStatusScreen extends StatefulWidget {
  final String email;
  final String password;

  const DemandeStatusScreen({
    super.key,
    required this.email,
    required this.password,
  });

  @override
  State<DemandeStatusScreen> createState() => _DemandeStatusScreenState();
}

class _DemandeStatusScreenState extends State<DemandeStatusScreen> {
  final _repository = AccountRepository();
  List<DemandeCompteModel> _demandes = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadDemandes());
  }

  Future<void> _loadDemandes() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final result = await _repository.getMyRequests(
      email: widget.email,
      password: widget.password,
    );
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (result.isSuccess) {
        _demandes = result.demandes;
      } else {
        _errorMessage = result.message;
      }
    });
  }

  Future<void> _openRequestForm() async {
    final submitted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AccountRequestScreen(
          email: widget.email,
          password: widget.password,
        ),
      ),
    );
    if (submitted == true && mounted) {
      await _loadDemandes();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Demande envoyée avec succès.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Suivi de mes demandes',
          style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _isLoading && _demandes.isEmpty && _errorMessage == null
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.darkGreen,
                    ),
                  )
                : RefreshIndicator(
                    color: AppColors.darkGreen,
                    onRefresh: _loadDemandes,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      children: [
                        if (_errorMessage != null)
                          _ErrorState(
                            message: _errorMessage!,
                            onRetry: _loadDemandes,
                          )
                        else if (_demandes.isEmpty)
                          _EmptyState(onCreateRequest: _openRequestForm)
                        else ...[
                          const Text(
                            'Retrouvez ici l’avancement de vos demandes de compte.',
                            style: TextStyle(
                              color: AppColors.greyText,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          for (final demande in _demandes) ...[
                            _DemandeCard(demande: demande),
                            const SizedBox(height: 14),
                          ],
                          if (_isLoading)
                            const Padding(
                              padding: EdgeInsets.all(12),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.darkGreen,
                                ),
                              ),
                            ),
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

class _DemandeCard extends StatelessWidget {
  final DemandeCompteModel demande;

  const _DemandeCard({required this.demande});

  String get _typeCompte {
    switch (demande.typeCompte) {
      case 'COURANT':
        return 'Compte Courant';
      case 'EPARGNE':
        return 'Compte Épargne';
      default:
        return 'Compte';
    }
  }

  String get _date {
    final date = demande.dateCreation.toLocal();
    final jour = date.day.toString().padLeft(2, '0');
    final mois = date.month.toString().padLeft(2, '0');
    final heure = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$jour/$mois/${date.year} à $heure:$minute';
  }

  String get _statusLabel {
    switch (demande.statut) {
      case 'VALIDEE':
        return 'Validée';
      case 'REFUSEE':
        return 'Refusée';
      default:
        return 'En attente';
    }
  }

  String get _statusDescription {
    switch (demande.statut) {
      case 'VALIDEE':
        return 'Votre demande a été approuvée. Votre compte est prêt.';
      case 'REFUSEE':
        return 'Votre demande a été refusée. Contactez votre agence pour plus d’informations.';
      default:
        return 'Votre demande est en cours de vérification par un conseiller.';
    }
  }

  Color get _statusForeground {
    switch (demande.statut) {
      case 'VALIDEE':
        return AppColors.darkGreen;
      case 'REFUSEE':
        return AppColors.error;
      default:
        return Colors.orange.shade900;
    }
  }

  Color get _statusBackground {
    switch (demande.statut) {
      case 'VALIDEE':
        return AppColors.lightGreen;
      case 'REFUSEE':
        return AppColors.error.withValues(alpha: 0.1);
      default:
        return Colors.amber.shade100;
    }
  }

  int get _currentStep => demande.statut == 'EN_ATTENTE' ? 1 : 2;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 1,
      shadowColor: AppColors.cardShadow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _typeCompte,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Demande #${demande.id}',
                        style: const TextStyle(
                          color: AppColors.greyText,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: _statusBackground,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel,
                    style: TextStyle(
                      color: _statusForeground,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Déposée le $_date',
              style: const TextStyle(color: AppColors.greyText, fontSize: 13),
            ),
            const SizedBox(height: 22),
            _RequestProgress(
              currentStep: _currentStep,
              isComplete: demande.statut != 'EN_ATTENTE',
              isRefused: demande.statut == 'REFUSEE',
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _statusBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _statusDescription,
                style: TextStyle(
                  color: _statusForeground,
                  height: 1.4,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RequestProgress extends StatelessWidget {
  final int currentStep;
  final bool isComplete;
  final bool isRefused;

  const _RequestProgress({
    required this.currentStep,
    required this.isComplete,
    required this.isRefused,
  });

  static const _labels = ['Demande envoyée', 'En cours d’examen', 'Décision'];

  @override
  Widget build(BuildContext context) {
    final completedColor = isRefused ? AppColors.error : AppColors.darkGreen;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < _labels.length; index++) ...[
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: index <= currentStep
                        ? completedColor
                        : AppColors.background,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    index < currentStep || (index == currentStep && isComplete)
                        ? (index == currentStep && isRefused
                              ? Icons.close
                              : Icons.check)
                        : Icons.circle,
                    size: index < currentStep || isComplete ? 15 : 9,
                    color: index <= currentStep
                        ? Colors.white
                        : AppColors.greyText.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  _labels[index],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: index <= currentStep
                        ? AppColors.text
                        : AppColors.greyText,
                    fontSize: 10,
                    fontWeight: index == currentStep
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (index < _labels.length - 1)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                height: 2,
                width: 24,
                color: index < currentStep
                    ? completedColor
                    : AppColors.background,
              ),
            ),
        ],
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onCreateRequest;

  const _EmptyState({required this.onCreateRequest});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 12),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.lightGreen,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.description_outlined,
              size: 34,
              color: AppColors.darkGreen,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Aucune demande de compte trouvée',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Déposez une demande pour suivre son avancement ici.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.greyText, height: 1.4),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onCreateRequest,
            icon: const Icon(Icons.add_card_outlined),
            label: const Text('Ouvrir un compte'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.darkGreen,
              shape: const StadiumBorder(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 12),
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 48,
            color: AppColors.error,
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.greyText, height: 1.4),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.darkGreen,
              side: const BorderSide(color: AppColors.darkGreen),
              shape: const StadiumBorder(),
            ),
          ),
        ],
      ),
    );
  }
}
