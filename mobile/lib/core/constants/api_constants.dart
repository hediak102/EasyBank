import 'package:flutter/foundation.dart';

class ApiConstants {
  /// Port du backend Spring Boot (server.port dans application.properties)
  static const int _port = 8081;

  /// Adresse du backend selon la plateforme :
  /// - Web (Edge/Chrome)    : localhost
  /// - Émulateur Android    : 10.0.2.2 (alias du PC hôte)
  /// - Autres (Windows...)  : localhost
  ///
  /// On utilise kIsWeb et defaultTargetPlatform (et pas dart:io Platform),
  /// car dart:io n'est pas supporté sur le web.
  static String get baseUrl {
    if (kIsWeb) return 'http://localhost:$_port';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:$_port';
    }
    return 'http://localhost:$_port';
  }

  static const String registerPath = '/api/auth/register';

  static String get registerUrl => '$baseUrl$registerPath';
}