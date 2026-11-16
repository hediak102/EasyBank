import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';
import 'admin_request.dart';

class AdminRequestApi {
  final String identifier;
  final String password;
  final http.Client _client;

  AdminRequestApi({
    required this.identifier,
    required this.password,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Map<String, String> get _headers => {
    'Authorization':
        'Basic ${base64Encode(utf8.encode('$identifier:$password'))}',
    'Accept': 'application/json',
  };

  String get _baseUrl => '${ApiConstants.baseUrl}/api/admin/demandes';

  Future<List<AdminRequest>> loadRequests() async {
    final response = await _client
        .get(Uri.parse(_baseUrl), headers: _headers)
        .timeout(const Duration(seconds: 15));
    _checkResponse(response);
    final body = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    return body
        .map((item) => AdminRequest.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> decide(int id, {required bool approve}) async {
    final action = approve ? 'approuver' : 'refuser';
    final response = await _client
        .post(Uri.parse('$_baseUrl/$id/$action'), headers: _headers)
        .timeout(const Duration(seconds: 15));
    _checkResponse(response);
  }

  Uri documentUri(int id) => Uri.parse('$_baseUrl/$id/document');

  void _checkResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    String? message;
    try {
      message =
          (jsonDecode(utf8.decode(response.bodyBytes))
                  as Map<String, dynamic>)['message']
              as String?;
    } on FormatException {
      message = null;
    }
    throw AdminRequestException(
      message ??
          switch (response.statusCode) {
            401 || 403 => 'Accès administrateur refusé.',
            404 => 'La demande est introuvable.',
            _ => 'Impossible de traiter la demande. Réessayez.',
          },
    );
  }
}

class AdminRequestException implements Exception {
  final String message;

  const AdminRequestException(this.message);

  @override
  String toString() => message;
}
