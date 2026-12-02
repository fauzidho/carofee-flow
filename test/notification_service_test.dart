import 'package:carofee_management_systm/services/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PushNotificationService helpers', () {
    test('resolveNotificationTitle returns fallback when title is empty', () {
      final title = PushNotificationService.resolveNotificationTitle(
        title: '',
        body: 'Produk sudah mendekati expired',
      );

      expect(title, 'Produk sudah mendekati expired');
    });

    test('buildNotificationId is deterministic for same payload', () {
      final id1 = PushNotificationService.buildNotificationId('notif-123');
      final id2 = PushNotificationService.buildNotificationId('notif-123');

      expect(id1, equals(id2));
      expect(id1, isNonZero);
    });
  });
}
