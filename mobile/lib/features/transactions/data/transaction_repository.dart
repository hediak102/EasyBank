import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models/compte.dart';
import 'models/depot_response.dart';
<<<<<<< HEAD
import 'models/retrait_response.dart';
=======
import 'models/operation_historique.dart';
>>>>>>> 5a302a3d962cfcb3a14284aec44841057a027654
import 'models/transfert_response.dart';
import 'transaction_api.dart';

class TransactionRepository {
  final TransactionApi _api;

  TransactionRepository({TransactionApi? api}) : _api = api ?? TransactionApi();

  Future<List<Compte>> loadComptes({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _api
          .getComptes(email: email, password: password)
          .timeout(const Duration(seconds: 10));
      _checkResponse(response);
      final body = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      return body
          .map((item) => Compte.fromJson(item as Map<String, dynamic>))
          .toList();
    } on TimeoutException {
      throw const TransactionException('Cannot reach the server');
    } on http.ClientException {
      throw const TransactionException('Cannot reach the server');
    }
  }

  Future<List<OperationHistorique>> loadOperations({
    required String email,
    required String password,
    String? nCompte,
    String? type,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) async {
    try {
      final response = await _api
          .getOperations(
            email: email,
            password: password,
            nCompte: nCompte,
            type: type,
            dateDebut: dateDebut,
            dateFin: dateFin,
          )
          .timeout(const Duration(seconds: 10));
      _checkResponse(response);
      final body = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      return body
          .map(
            (item) =>
                OperationHistorique.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    } on TimeoutException {
      throw const TransactionException('Cannot reach the server');
    } on http.ClientException {
      throw const TransactionException('Cannot reach the server');
    }
  }

  Future<DepotResponse> deposer({
    required String email,
    required String password,
    required String nCompte,
    required double montant,
  }) async {
    try {
      final response = await _api
          .deposer(
            email: email,
            password: password,
            nCompte: nCompte,
            montant: montant,
          )
          .timeout(const Duration(seconds: 10));
      _checkResponse(response);
      return DepotResponse.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } on TimeoutException {
      throw const TransactionException('Cannot reach the server');
    } on http.ClientException {
      throw const TransactionException('Cannot reach the server');
    }
  }

  Future<RetraitResponse> retirer({
    required String email,
    required String password,
    required String nCompte,
    required double montant,
  }) async {
    try {
      final response = await _api
          .retirer(
            email: email,
            password: password,
            nCompte: nCompte,
            montant: montant,
          )
          .timeout(const Duration(seconds: 10));
      _checkResponse(response);
      return RetraitResponse.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } on TimeoutException {
      throw const TransactionException('Cannot reach the server');
    } on http.ClientException {
      throw const TransactionException('Cannot reach the server');
    }
  }

  Future<TransfertResponse> transferer({
    required String email,
    required String password,
    required String nCompteSource,
    required String nCompteDestination,
    required double montant,
    required String motif,
  }) async {
    try {
      final response = await _api
          .transferer(
            email: email,
            password: password,
            nCompteSource: nCompteSource,
            nCompteDestination: nCompteDestination,
            montant: montant,
            motif: motif,
          )
          .timeout(const Duration(seconds: 10));
      _checkResponse(response);
      return TransfertResponse.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } on TimeoutException {
      throw const TransactionException('Cannot reach the server');
    } on http.ClientException {
      throw const TransactionException('Cannot reach the server');
    }
  }

  Future<void> verifierCompteDestination({
    required String email,
    required String password,
    required String nCompteDestination,
  }) async {
    try {
      final response = await _api
          .verifierCompteDestination(
            email: email,
            password: password,
            nCompteDestination: nCompteDestination,
          )
          .timeout(const Duration(seconds: 10));
      _checkResponse(response);
    } on TimeoutException {
      throw const TransactionException('Cannot reach the server');
    } on http.ClientException {
      throw const TransactionException('Cannot reach the server');
    }
  }

  void _checkResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    if (response.statusCode == 401) {
      throw const TransactionException('Session expired, please log in again');
    }

    if (response.statusCode == 400 ||
        response.statusCode == 403 ||
        response.statusCode == 404) {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map<String, dynamic> && body['message'] != null) {
        throw TransactionException(body['message'].toString());
      }
    }

    throw TransactionException(
      'Request failed with status ${response.statusCode}',
    );
  }
}

class TransactionException implements Exception {
  final String message;

  const TransactionException(this.message);
}
