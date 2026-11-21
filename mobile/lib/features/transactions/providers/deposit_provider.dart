import 'package:flutter/foundation.dart';

import '../data/models/compte.dart';
import '../data/models/depot_response.dart';
<<<<<<< HEAD
import '../data/models/retrait_response.dart';
=======
import '../data/models/operation_historique.dart';
>>>>>>> 5a302a3d962cfcb3a14284aec44841057a027654
import '../data/models/transfert_response.dart';
import '../data/transaction_repository.dart';

class DepositProvider extends ChangeNotifier {
  final TransactionRepository _repository;

  String? _email;
  String? _password;
  bool _isLoading = false;
  String? _errorMessage;
  List<Compte> _comptes = [];
  List<OperationHistorique> _operations = [];

  DepositProvider({TransactionRepository? repository})
    : _repository = repository ?? TransactionRepository();

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<Compte> get comptes => List.unmodifiable(_comptes);
  List<OperationHistorique> get operations => List.unmodifiable(_operations);

  // Keep the credentials in memory so requests use the existing Basic auth.
  void setCredentials({required String email, required String password}) {
    _email = email;
    _password = password;
  }

  void clearSession() {
    _email = null;
    _password = null;
    _comptes = [];
    _operations = [];
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> loadComptes() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _comptes = await _repository.loadComptes(
        email: _requiredEmail,
        password: _requiredPassword,
      );
      return true;
    } on TransactionException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loadOperations({
    String? nCompte,
    String? type,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _operations = await _repository.loadOperations(
        email: _requiredEmail,
        password: _requiredPassword,
        nCompte: nCompte,
        type: type,
        dateDebut: dateDebut,
        dateFin: dateFin,
      );
      return true;
    } on TransactionException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<DepotResponse?> deposer(String nCompte, double montant) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await _repository.deposer(
        email: _requiredEmail,
        password: _requiredPassword,
        nCompte: nCompte,
        montant: montant,
      );
      return response;
    } on TransactionException catch (error) {
      _errorMessage = error.message;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<RetraitResponse?> retirer(String nCompte, double montant) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      return await _repository.retirer(
        email: _requiredEmail,
        password: _requiredPassword,
        nCompte: nCompte,
        montant: montant,
      );
    } on TransactionException catch (error) {
      _errorMessage = error.message;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<TransfertResponse?> transferer({
    required String nCompteSource,
    required String nCompteDestination,
    required double montant,
    required String motif,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final response = await _repository.transferer(
        email: _requiredEmail,
        password: _requiredPassword,
        nCompteSource: nCompteSource,
        nCompteDestination: nCompteDestination,
        montant: montant,
        motif: motif,
      );
      return response;
    } on TransactionException catch (error) {
      _errorMessage = error.message;
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> verifierCompteDestination(String nCompteDestination) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.verifierCompteDestination(
        email: _requiredEmail,
        password: _requiredPassword,
        nCompteDestination: nCompteDestination,
      );
      return true;
    } on TransactionException catch (error) {
      _errorMessage = error.message;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String get _requiredEmail =>
      _email ?? (throw StateError('Client credentials are not set.'));
  String get _requiredPassword =>
      _password ?? (throw StateError('Client credentials are not set.'));
}
