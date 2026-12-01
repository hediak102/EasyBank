import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/constants/app_colors.dart';
import 'package:mobile/features/notifications/data/notification_model.dart';
import 'package:mobile/features/notifications/data/notification_repository.dart';
import 'package:mobile/features/notifications/screens/notifications_screen.dart';

void main() {
  test('NotificationModel.fromJson reads the API fields', () {
    final notification = NotificationModel.fromJson({
      'id': 12,
      'titre': 'Demande de compte approuvée',
      'message': 'Votre compte est prêt.',
      'type': 'DEMANDE_VALIDEE',
      'lu': false,
      'dateCreation': '2026-12-01T10:30:00',
      'demandeId': 4,
    });

    expect(notification.id, 12);
    expect(notification.titre, 'Demande de compte approuvée');
    expect(notification.type, 'DEMANDE_VALIDEE');
    expect(notification.lu, isFalse);
    expect(notification.dateCreation, DateTime(2026, 12, 1, 10, 30));
    expect(notification.demandeId, 4);
  });

  testWidgets('affiche les états lus et non lus différemment', (tester) async {
    final repository = _FakeNotificationRepository([
      _notification(id: 1, lu: false, titre: 'Demande approuvée'),
      _notification(id: 2, lu: true, titre: 'Demande refusée'),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: NotificationsScreen(
          email: 'client@example.com',
          password: 'secret',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final unreadCard = tester.widget<Card>(
      find.byKey(const ValueKey('notification-card-1')),
    );
    final readCard = tester.widget<Card>(
      find.byKey(const ValueKey('notification-card-2')),
    );
    expect(unreadCard.color, AppColors.lightGreen.withValues(alpha: 0.65));
    expect(readCard.color, Colors.white);
    expect(
      find.byKey(const ValueKey('notification-unread-dot-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('notification-unread-dot-2')),
      findsNothing,
    );
    expect(find.text('Tout lire'), findsOneWidget);
  });
}

NotificationModel _notification({
  required int id,
  required bool lu,
  required String titre,
}) {
  return NotificationModel(
    id: id,
    titre: titre,
    message: 'Votre demande a été traitée.',
    type: 'DEMANDE_VALIDEE',
    lu: lu,
    dateCreation: DateTime(2026, 12, 1, 10, 30),
    demandeId: id,
  );
}

class _FakeNotificationRepository extends NotificationRepository {
  final List<NotificationModel> notifications;

  _FakeNotificationRepository(this.notifications);

  @override
  Future<List<NotificationModel>> getNotifications({
    required String email,
    required String password,
  }) async {
    return notifications;
  }
}
