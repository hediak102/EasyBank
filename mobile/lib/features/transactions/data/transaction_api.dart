import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';

class TransactionApi {
  final http.Client _client;

  TransactionApi({http.Client? client}) : _client = client ?? http.Client();

  Map<String, String> _headers(String email, String password) {
    final credentials = base64Encode(utf8.encode('$email:$password'));
    return {
      'Authorization': 'Basic $credentials',
      'Accept': 'application/json',
      'Content-Type': 'application/json; charset=UTF-8',
    };
  }

  Future<http.Response> getComptes({
    required String email,
    required String password,
  }) {
    return _client.get(
      Uri.parse('${ApiConstants.baseUrl}/api/client/comptes'),
      headers: _headers(email, password),
    );
  }

  Future<http.Response> getOperations({
    required String email,
    required String password,
    String? nCompte,
    String? type,
    DateTime? dateDebut,
    DateTime? dateFin,
  }) {
    final query = <String, String>{};
    if (nCompte != null && nCompte.isNotEmpty) query['nCompte'] = nCompte;
    if (type != null && type.isNotEmpty) query['type'] = type;
    if (dateDebut != null) {
      query['dateDebut'] =
          '${dateDebut.year}-${dateDebut.month.toString().padLeft(2, '0')}-${dateDebut.day.toString().padLeft(2, '0')}';
    }
    if (dateFin != null) {
      query['dateFin'] =
          '${dateFin.year}-${dateFin.month.toString().padLeft(2, '0')}-${dateFin.day.toString().padLeft(2, '0')}';
    }

    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/api/client/comptes/operations',
    ).replace(queryParameters: query);
    return _client.get(uri, headers: _headers(email, password));
  }

  Future<http.Response> deposer({
    required String email,
    required String password,
    required String nCompte,
    required double montant,
  }) {
    return _client.post(
      Uri.parse('${ApiConstants.baseUrl}/api/client/comptes/$nCompte/depot'),
      headers: _headers(email, password),
      body: jsonEncode({'montant': montant}),
    );
  }

  Future<http.Response> retirer({
    required String email,
    required String password,
    required String nCompte,
    required double montant,
  }) {
    return _client.post(
      Uri.parse('${ApiConstants.baseUrl}/api/client/comptes/$nCompte/retrait'),
      headers: _headers(email, password),
      body: jsonEncode({'montant': montant}),
    );
  }

  Future<http.Response> verifierCompteDestination({
    required String email,
    required String password,
    required String nCompteDestination,
  }) {
    return _client.get(
      Uri.parse(
        '${ApiConstants.baseUrl}/api/client/comptes/$nCompteDestination/verification',
      ),
      headers: _headers(email, password),
    );
  }

  Future<http.Response> transferer({
    required String email,
    required String password,
    required String nCompteSource,
    required String nCompteDestination,
    required double montant,
    required String motif,
  }) {
    return _client.post(
      Uri.parse(
        '${ApiConstants.baseUrl}/api/client/comptes/$nCompteSource/transfert',
      ),
      headers: _headers(email, password),
      body: jsonEncode({
        'nCompteDestination': nCompteDestination,
        'montant': montant,
        'motif': motif,
      }),
    );
  }
}
