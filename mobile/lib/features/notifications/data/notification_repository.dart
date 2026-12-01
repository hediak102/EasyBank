import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'notification_api.dart';
import 'notification_model.dart';

class NotificationRepository {
  final NotificationApi _api;

  NotificationRepository({NotificationApi? api})
    : _api = api ?? NotificationApi();

  Future<List<NotificationModel>> getNotifications({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _api
          .getNotifications(email: email, password: password)
          .timeout(const Duration(seconds: 15));
      _ensureSuccess(response);
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
      return data
          .map(
            (item) => NotificationModel.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    } on TimeoutException {
      throw const NotificationRepositoryException(
        'Le serveur met trop de temps à répondre.',
      );
    } on http.ClientException {
      throw const NotificationRepositoryException(
        'Impossible de contacter le serveur.',
      );
    } on FormatException {
      throw const NotificationRepositoryException(
        'Impossible de lire la réponse du serveur.',
      );
    } on TypeError {
      throw const NotificationRepositoryException(
        'Impossible de lire la réponse du serveur.',
      );
    }
  }

  Future<int> getUnreadCount({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _api
          .getUnreadCount(email: email, password: password)
          .timeout(const Duration(seconds: 15));
      _ensureSuccess(response);
      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      return (data['unreadCount'] as num).toInt();
    } on TimeoutException {
      throw const NotificationRepositoryException(
        'Le serveur met trop de temps à répondre.',
      );
    } on http.ClientException {
      throw const NotificationRepositoryException(
        'Impossible de contacter le serveur.',
      );
    } on FormatException {
      throw const NotificationRepositoryException(
        'Impossible de lire la réponse du serveur.',
      );
    } on TypeError {
      throw const NotificationRepositoryException(
        'Impossible de lire la réponse du serveur.',
      );
    }
  }

  Future<NotificationModel> markAsRead({
    required String email,
    required String password,
    required int id,
  }) async {
    try {
      final response = await _api
          .markAsRead(email: email, password: password, id: id)
          .timeout(const Duration(seconds: 15));
      _ensureSuccess(response);
      return NotificationModel.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } on TimeoutException {
      throw const NotificationRepositoryException(
        'Le serveur met trop de temps à répondre.',
      );
    } on http.ClientException {
      throw const NotificationRepositoryException(
        'Impossible de contacter le serveur.',
      );
    } on FormatException {
      throw const NotificationRepositoryException(
        'Impossible de lire la réponse du serveur.',
      );
    } on TypeError {
      throw const NotificationRepositoryException(
        'Impossible de lire la réponse du serveur.',
      );
    }
  }

  Future<void> markAllAsRead({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _api
          .markAllAsRead(email: email, password: password)
          .timeout(const Duration(seconds: 15));
      _ensureSuccess(response);
    } on TimeoutException {
      throw const NotificationRepositoryException(
        'Le serveur met trop de temps à répondre.',
      );
    } on http.ClientException {
      throw const NotificationRepositoryException(
        'Impossible de contacter le serveur.',
      );
    } on FormatException {
      throw const NotificationRepositoryException(
        'Impossible de lire la réponse du serveur.',
      );
    }
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;

    final body = utf8.decode(response.bodyBytes);
    if (response.statusCode == 401) {
      throw const NotificationRepositoryException(
        'Votre session a expiré. Veuillez vous reconnecter.',
      );
    }

    try {
      final data = jsonDecode(body) as Map<String, dynamic>;
      if (data['message'] != null) {
        throw NotificationRepositoryException(data['message'].toString());
      }
    } on FormatException {
      // Use the status-specific message below when the response is not JSON.
    } on TypeError {
      // Use the status-specific message below when the response is not an object.
    }

    if (response.statusCode == 403) {
      throw const NotificationRepositoryException('Accès refusé.');
    }
    if (response.statusCode == 404) {
      throw const NotificationRepositoryException('Notification introuvable.');
    }
    throw NotificationRepositoryException(
      'Une erreur est survenue (${response.statusCode}). Réessayez plus tard.',
    );
  }
}

class NotificationRepositoryException implements Exception {
  final String message;

  const NotificationRepositoryException(this.message);
}
