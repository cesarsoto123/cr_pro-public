import 'dart:async';
import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/data/active_session_hive.dart';
import '../../../core/services/notification_service.dart';
import 'isolated_hive_active_session_repository.dart';
import 'isolated_hive_workout_runtime_store.dart';
import 'workout_notification_action_handler.dart';

/// Entry point executed by flutter_local_notifications in a background isolate.
@pragma('vm:entry-point')
void workoutNotificationBackgroundHandler(NotificationResponse response) {
  DartPluginRegistrant.ensureInitialized();
  unawaited(_run(response));
}

Future<void> _run(NotificationResponse response) async {
  try {
    if (response.actionId != 'complete_next_set') {
      return;
    }

    final payload = response.payload;
    if (payload == null) {
      return;
    }

    final parts = payload.split('|');
    if (parts.length != 3) {
      return;
    }

    final sessionId = parts[1];
    final hiveDir = parts[2];
    if (sessionId.isEmpty || hiveDir.isEmpty) {
      return;
    }

    await ActiveSessionHive.initAt(hiveDir);
    final box = ActiveSessionHive.box;
    final scheduler = LocalNotificationScheduler();
    await scheduler.initialize();

    await handleCompleteNextSet(
      repository: IsolatedHiveActiveSessionRepository(box),
      runtime: IsolatedHiveWorkoutRuntimeStore(box),
      scheduler: scheduler,
      sessionId: sessionId,
      hiveDir: hiveDir,
      nowMs: DateTime.now().millisecondsSinceEpoch,
    );
  } catch (_) {
    // The background isolate has no UI; the app reconciles on the next open.
  }
}
