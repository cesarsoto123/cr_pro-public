import 'package:cr_pro/core/services/notification_ids.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('los IDs son estables y distintos por tipo', () {
    expect(
      restEndNotificationId('s', 'e', 1),
      restEndNotificationId('s', 'e', 1),
    );
    expect(
      restEndNotificationId('s', 'e', 1),
      isNot(restCountdownNotificationId('s', 'e', 1)),
    );
    expect(
      restEndNotificationId('s', 'e', 1),
      isNot(restAlertNotificationId('s', 'e', 1)),
    );
  });

  test('solo programa el aviso 3-2-1 si quedan más de 3 s', () {
    expect(shouldScheduleRestAlert(endsAtMs: 10000, nowMs: 5000), isTrue);
    expect(shouldScheduleRestAlert(endsAtMs: 8000, nowMs: 5000), isFalse);
    expect(shouldScheduleRestAlert(endsAtMs: 5000, nowMs: 5000), isFalse);
  });
}
