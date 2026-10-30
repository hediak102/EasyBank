import 'dart:io';

class ApiConstants {
  static const String localhostBaseUrl = 'http://localhost:8081';
  static const String androidEmulatorBaseUrl = 'http://10.0.2.2:8081';
  static const String backendUrl = localhostBaseUrl;
  static const String registerEndpoint = '/api/auth/register';
  static const String registerPath = registerEndpoint;

  static String get baseUrl {
    if (Platform.isAndroid) {
      return androidEmulatorBaseUrl;
    }
    return localhostBaseUrl;
  }

  static String get registerUrl => '$baseUrl$registerEndpoint';
}
