import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/main.dart';

void main() {
  testWidgets('affiche la connexion', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Heureux de vous revoir'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(find.text('Administrateur'), findsOneWidget);
  });
}
