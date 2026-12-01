import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'account_api.dart';
import 'demande_compte_model.dart';

class AccountRepository {
  final AccountApi _api;

  AccountRepository({AccountApi? api}) : _api = api ?? AccountApi();

  Future<AccountRequestsResult> getMyRequests({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _api
          .getMyRequests(email: email, password: password)
          .timeout(const Duration(seconds: 20));
      final body = utf8.decode(response.bodyBytes);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(body) as List<dynamic>;
        final demandes = decoded
            .map(
              (item) =>
                  DemandeCompteModel.fromJson(item as Map<String, dynamic>),
            )
            .toList();
        return AccountRequestsResult.success(demandes);
      }
      return AccountRequestsResult.failure(_message(response.statusCode, body));
    } on TimeoutException {
      return AccountRequestsResult.failure(
        'Le serveur met trop de temps à répondre.',
      );
    } on http.ClientException {
      return AccountRequestsResult.failure(
        'Impossible de contacter le serveur.',
      );
    } on FormatException {
      return AccountRequestsResult.failure(
        'Impossible de lire la réponse du serveur.',
      );
    }
  }

  Future<AccountResult> requestAccount({
    required String email,
    required String password,
    required String typeCompte,
    required Uint8List imageBytes,
    required String imageName,
  }) async {
    try {
      final response = await _api
          .requestAccount(
            email: email,
            password: password,
            typeCompte: typeCompte,
            imageBytes: imageBytes,
            imageName: imageName,
          )
          .timeout(const Duration(seconds: 20));
      final body = utf8.decode(response.bodyBytes);
      if (response.statusCode == 201) {
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        return AccountResult.success(
          'Demande envoyée. Statut : ${_status(decoded['statut'])}.',
        );
      }
      return AccountResult.failure(_message(response.statusCode, body));
    } on TimeoutException {
      return AccountResult.failure('Le serveur met trop de temps à répondre.');
    } on http.ClientException {
      return AccountResult.failure('Impossible de contacter le serveur.');
    }
  }

  String _status(dynamic value) {
    switch (value) {
      case 'EN_ATTENTE':
        return 'En attente';
      case 'VALIDEE':
        return 'Validée';
      case 'REFUSEE':
        return 'Refusée';
      default:
        return 'En attente';
    }
  }

  String _message(int status, String body) {
    try {
      final message = (jsonDecode(body) as Map<String, dynamic>)['message'];
      if (message != null) return message.toString();
    } catch (_) {}
    if (status == 401) return 'Vous devez vous identifier pour continuer.';
    if (status == 403) return 'Accès refusé.';
    if (status == 413) return 'La photo de la CIN ne doit pas dépasser 5 Mo.';
    return 'Une erreur est survenue. Réessayez plus tard.';
  }
}

class AccountResult {
  final bool isSuccess;
  final String message;

  const AccountResult._(this.isSuccess, this.message);
  factory AccountResult.success(String message) =>
      AccountResult._(true, message);
  factory AccountResult.failure(String message) =>
      AccountResult._(false, message);
}

class AccountRequestsResult {
  final bool isSuccess;
  final String message;
  final List<DemandeCompteModel> demandes;

  const AccountRequestsResult._({
    required this.isSuccess,
    required this.message,
    required this.demandes,
  });

  factory AccountRequestsResult.success(List<DemandeCompteModel> demandes) {
    return AccountRequestsResult._(
      isSuccess: true,
      message: '',
      demandes: demandes,
    );
  }

  factory AccountRequestsResult.failure(String message) {
    return AccountRequestsResult._(
      isSuccess: false,
      message: message,
      demandes: const [],
    );
  }
}
