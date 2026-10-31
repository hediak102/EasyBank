import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';
import 'models/register_request.dart';

class AuthApi {
  final http.Client _client;

  AuthApi({http.Client? client}) : _client = client ?? http.Client();

  /// Envoie la demande d'inscription au backend (POST /api/auth/register).
  /// Retourne la réponse HTTP brute : la décision succès/erreur
  /// est prise dans AuthRepository.
  Future<http.Response> register(RegisterRequest request) {
    return _client.post(
      Uri.parse(ApiConstants.registerUrl),
      headers: const {
        'Content-Type': 'application/json; charset=UTF-8',
        'Accept': 'application/json',
      },
      body: jsonEncode(request.toJson()),
    );
  }
}