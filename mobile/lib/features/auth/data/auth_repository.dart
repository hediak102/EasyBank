import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_api.dart';
import 'models/register_request.dart';

class AuthRepository {
  final AuthApi _authApi;

  AuthRepository({AuthApi? authApi}) : _authApi = authApi ?? AuthApi();

  Future<Result<void>> register(RegisterRequest request) async {
    try {
      final response = await _authApi
          .register(request)
          .timeout(const Duration(seconds: 15));

      // On décode les octets en UTF-8 pour garder les accents (é, à, ...)
      final body = utf8.decode(response.bodyBytes);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return Result.success(message: 'Inscription réussie');
      }

      return Result.failure(_messageFromResponse(response.statusCode, body));
    } on TimeoutException {
      return Result.failure('Le serveur met trop de temps à répondre.');
    } on http.ClientException {
      return Result.failure(
        'Impossible de contacter le serveur. Vérifiez votre connexion.',
      );
    }
  }

  /// Cherche d'abord un message envoyé par le backend (champ "message"),
  /// sinon utilise un message par défaut selon le code HTTP.
  String _messageFromResponse(int statusCode, String body) {
    final backendMessage = _extractBackendMessage(body);
    if (backendMessage != null && (statusCode == 400 || statusCode == 409)) {
      return backendMessage;
    }

    switch (statusCode) {
      case 400:
        return 'Données invalides. Vérifiez les informations saisies.';
      case 409:
        return 'Email ou CIN déjà utilisé.';
      case 401:
      case 403:
        return 'Accès refusé par le serveur.';
      case 404:
        return 'Service introuvable.';
      case 500:
        return 'Erreur serveur. Réessayez plus tard.';
      default:
        return backendMessage ?? 'Une erreur est survenue. Réessayez.';
    }
  }

  String? _extractBackendMessage(String body) {
    if (body.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded['message'] != null) {
        return decoded['message'].toString();
      }
    } catch (_) {
      // Le corps n'est pas du JSON : on l'ignore.
    }
    return null;
  }
}

class Result<T> {
  final bool isSuccess;
  final String message;
  final T? data;

  const Result._({required this.isSuccess, required this.message, this.data});

  factory Result.success({required String message, T? data}) {
    return Result._(isSuccess: true, message: message, data: data);
  }

  factory Result.failure(String message) {
    return Result._(isSuccess: false, message: message);
  }
}