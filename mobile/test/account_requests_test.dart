import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/features/account/data/account_api.dart';
import 'package:mobile/features/account/data/account_repository.dart';

void main() {
  test(
    'loads the authenticated client requests from the status endpoint',
    () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/comptes/demandes');
        expect(
          request.headers['Authorization'],
          'Basic ${base64Encode(utf8.encode('client@example.com:secret'))}',
        );
        return http.Response(
          jsonEncode([
            {
              'id': 42,
              'typeCompte': 'EPARGNE',
              'statut': 'EN_ATTENTE',
              'dateCreation': '2026-12-01T10:30:00',
            },
          ]),
          200,
        );
      });
      final repository = AccountRepository(api: AccountApi(client: client));

      final result = await repository.getMyRequests(
        email: 'client@example.com',
        password: 'secret',
      );

      expect(result.isSuccess, isTrue);
      expect(result.demandes, hasLength(1));
      expect(result.demandes.single.id, 42);
      expect(result.demandes.single.typeCompte, 'EPARGNE');
      expect(result.demandes.single.statut, 'EN_ATTENTE');
      expect(
        result.demandes.single.dateCreation,
        DateTime(2026, 12, 1, 10, 30),
      );
    },
  );

  test('maps authentication errors to a French message', () async {
    final client = MockClient(
      (_) async => http.Response('{"status":401}', 401),
    );
    final repository = AccountRepository(api: AccountApi(client: client));

    final result = await repository.getMyRequests(
      email: 'client@example.com',
      password: 'secret',
    );

    expect(result.isSuccess, isFalse);
    expect(result.message, 'Vous devez vous identifier pour continuer.');
  });
}
