import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:mobile/main.dart';
import 'package:mobile/features/home/screens/client_home_screen.dart';
import 'package:mobile/features/transactions/data/models/compte.dart';
import 'package:mobile/features/transactions/data/transaction_repository.dart';
import 'package:mobile/features/transactions/providers/deposit_provider.dart';

void main() {
  testWidgets('affiche la connexion', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Heureux de vous revoir'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(find.text('Administrateur'), findsOneWidget);
  });

  testWidgets('affiche tous les comptes et leurs soldes', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final provider = DepositProvider(repository: _FakeTransactionRepository());
    provider.setCredentials(email: 'client@example.com', password: 'secret');

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: ClientHomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Compte courant'), findsOneWidget);
    expect(find.text('Compte épargne'), findsOneWidget);
    expect(find.text('1 250,50 DT'), findsOneWidget);
    expect(find.text('980,00 DT'), findsOneWidget);
    expect(find.text('2 230,50 DT'), findsOneWidget);
    expect(find.text('Déposer'), findsOneWidget);
  });

  testWidgets('affiche les détails du compte sélectionné', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    final provider = DepositProvider(repository: _FakeTransactionRepository());
    provider.setCredentials(email: 'client@example.com', password: 'secret');

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: const MaterialApp(home: ClientHomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final savingsAccount = find.text('Compte épargne');
    await tester.tap(savingsAccount);
    await tester.pumpAndSettle();

    expect(find.text('Détails du compte'), findsOneWidget);
    expect(find.text('87654321'), findsOneWidget);
    expect(find.text('Solde disponible'), findsOneWidget);

    await tester.tap(find.text('Fermer'));
    await tester.pumpAndSettle();

    expect(find.text('Solde du compte ••••4321'), findsOneWidget);
    expect(find.text('980,00 DT'), findsNWidgets(2));
    expect(find.text('2 230,50 DT'), findsNothing);
  });
}

class _FakeTransactionRepository extends TransactionRepository {
  @override
  Future<List<Compte>> loadComptes({
    required String email,
    required String password,
  }) async {
    return const [
      Compte(nCompte: '12345678', typeCompte: 'COURANT', solde: 1250.5),
      Compte(nCompte: '87654321', typeCompte: 'EPARGNE', solde: 980),
    ];
  }
}
