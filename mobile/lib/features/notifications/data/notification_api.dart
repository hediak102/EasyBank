import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/constants/api_constants.dart';

class NotificationApi {
  final http.Client _client;

  NotificationApi({http.Client? client}) : _client = client ?? http.Client();

  Map<String, String> _headers(String email, String password) {
    final credentials = base64Encode(utf8.encode('$email:$password'));
    return {
      'Authorization': 'Basic $credentials',
      'Accept': 'application/json',
    };
  }

  Future<http.Response> getNotifications({
    required String email,
    required String password,
  }) {
    return _client.get(
      Uri.parse('${ApiConstants.baseUrl}/api/client/notifications'),
      headers: _headers(email, password),
    );
  }

  Future<http.Response> getUnreadCount({
    required String email,
    required String password,
  }) {
    return _client.get(
      Uri.parse(
        '${ApiConstants.baseUrl}/api/client/notifications/unread-count',
      ),
      headers: _headers(email, password),
    );
  }

  Future<http.Response> markAsRead({
    required String email,
    required String password,
    required int id,
  }) {
    return _client.put(
      Uri.parse('${ApiConstants.baseUrl}/api/client/notifications/$id/lire'),
      headers: _headers(email, password),
    );
  }

  Future<http.Response> markAllAsRead({
    required String email,
    required String password,
  }) {
    return _client.put(
      Uri.parse('${ApiConstants.baseUrl}/api/client/notifications/lire-tout'),
      headers: _headers(email, password),
    );
  }
}
