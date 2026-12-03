import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/notification_service.dart';

/// Payload de la última notificación tocada. La app lo consume para navegar
/// a la sesión activa cuando el router y la sesión están listos.
class NotificationTapController extends Notifier<String?> {
  @override
  String? build() => null;

  void setPayload(String? payload) {
    state = payload;
  }

  void clear() {
    state = null;
  }
}

final notificationTapProvider =
    NotifierProvider<NotificationTapController, String?>(
      NotificationTapController.new,
    );

final notificationBackgroundHandlerProvider =
    Provider<BackgroundNotificationHandler?>((ref) => null);

final notificationSchedulerProvider = Provider<NotificationScheduler>((ref) {
  return LocalNotificationScheduler(
    onNotificationTap: (payload) {
      ref.read(notificationTapProvider.notifier).setPayload(payload);
    },
    onBackgroundAction: ref.watch(notificationBackgroundHandlerProvider),
  );
});
