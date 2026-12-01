import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';

class AccountApi {
  final http.Client _client;

  AccountApi({http.Client? client}) : _client = client ?? http.Client();

  Future<http.Response> getMyRequests({
    required String email,
    required String password,
  }) {
    final credentials = base64Encode(utf8.encode('$email:$password'));
    return _client.get(
      Uri.parse('${ApiConstants.baseUrl}/api/comptes/demandes'),
      headers: {
        'Authorization': 'Basic $credentials',
        'Accept': 'application/json',
      },
    );
  }

  Future<http.Response> requestAccount({
    required String email,
    required String password,
    required String typeCompte,
    required Uint8List imageBytes,
    required String imageName,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConstants.baseUrl}/api/comptes/demandes'),
    );
    final credentials = base64Encode(utf8.encode('$email:$password'));
    request.headers['Authorization'] = 'Basic $credentials';
    request.files.add(
      http.MultipartFile.fromBytes(
        'cinDocument',
        imageBytes,
        filename: imageName,
      ),
    );
    request.fields['typeCompte'] = typeCompte;
    return http.Response.fromStream(await _client.send(request));
  }
}
