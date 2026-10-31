import 'package:flutter/foundation.dart';

import '../data/auth_repository.dart';
import '../data/models/register_request.dart';

class AuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;

  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  AuthProvider({AuthRepository? authRepository})
      : _authRepository = authRepository ?? AuthRepository();

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  /// Retourne true si l'inscription a réussi, false sinon.
  /// L'écran peut ainsi naviguer sans relire les messages.
  Future<bool> register(RegisterRequest request) async {
    // Empêche un double envoi si l'utilisateur appuie deux fois
    if (_isLoading) return false;

    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    final result = await _authRepository.register(request);

    _isLoading = false;

    if (result.isSuccess) {
      _successMessage = result.message;
    } else {
      _errorMessage = result.message;
    }

    notifyListeners();
    return result.isSuccess;
  }

  /// À appeler depuis un événement (onChanged, onPressed...),
  /// pas pendant la construction d'un widget (build / initState).
  void clearMessages() {
    if (_errorMessage == null && _successMessage == null) return;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }
}