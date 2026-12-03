import 'dart:typed_data';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'notification_ids.dart';

typedef BackgroundNotificationHandler = void Function(
  NotificationResponse response,
);

abstract interface class NotificationScheduler {
  Future<void> initialize();

  Future<bool> requestPermission();

  Future<void> showWorkoutOngoing({
    required String title,
    required String body,
    required int startedAtMs,
    required String actionId,
    required String actionLabel,
    required String payload,
    required bool actionOpensApp,
  });

  Future<void> cancelWorkoutOngoing();

  Future<void> showRestCountdown({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
    required String title,
    required String body,
    required int endsAtMs,
    required String payload,
  });

  Future<void> cancelRestCountdown({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
  });

  Future<void> scheduleRestCountdownAlert({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
    required int endsAtMs,
    required String body,
  });

  Future<void> cancelRestCountdownAlert({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
  });

  Future<void> scheduleRestTimer({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
    required int endsAtMs,
  });

  Future<void> cancelRestTimer({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
  });

  Future<void> cancelAll();
}

typedef NotificationTapCallback = void Function(String? payload);

class LocalNotificationScheduler implements NotificationScheduler {
  LocalNotificationScheduler({this.onNotificationTap, this.onBackgroundAction});

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  final NotificationTapCallback? onNotificationTap;
  final BackgroundNotificationHandler? onBackgroundAction;

  bool _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    tzdata.initializeTimeZones();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (response) {
        onNotificationTap?.call(response.payload);
      },
      onDidReceiveBackgroundNotificationResponse: onBackgroundAction,
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      onNotificationTap?.call(launchDetails?.notificationResponse?.payload);
    }

    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    await initialize();

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final androidGranted = await android?.requestNotificationsPermission();

    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final iosGranted = await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );

    return androidGranted ?? iosGranted ?? true;
  }

  @override
  Future<void> showWorkoutOngoing({
    required String title,
    required String body,
    required int startedAtMs,
    required String actionId,
    required String actionLabel,
    required String payload,
    required bool actionOpensApp,
  }) async {
    await initialize();

    final android = AndroidNotificationDetails(
      'workout_ongoing_v1',
      'Entrenamiento en curso',
      channelDescription: 'Tarjeta del entrenamiento activo',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      playSound: false,
      enableVibration: false,
      ongoing: true,
      autoCancel: false,
      onlyAlertOnce: true,
      showWhen: true,
      when: startedAtMs,
      usesChronometer: true,
      visibility: NotificationVisibility.public,
      category: AndroidNotificationCategory.workout,
      actions: <AndroidNotificationAction>[
        AndroidNotificationAction(
          actionId,
          actionLabel,
          showsUserInterface: actionOpensApp,
          cancelNotification: false,
        ),
      ],
    );

    await _plugin.show(
      id: workoutOngoingNotificationId,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: android,
        iOS: const DarwinNotificationDetails(
          presentAlert: false,
          presentSound: false,
          presentBadge: false,
        ),
      ),
      payload: payload,
    );
  }

  @override
  Future<void> cancelWorkoutOngoing() async {
    await initialize();
    await _plugin.cancel(id: workoutOngoingNotificationId);
  }

  @override
  Future<void> showRestCountdown({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
    required String title,
    required String body,
    required int endsAtMs,
    required String payload,
  }) async {
    await initialize();

    final remaining = endsAtMs - DateTime.now().millisecondsSinceEpoch;
    if (remaining <= 0) {
      await cancelRestCountdown(
        sessionId: sessionId,
        exerciseId: exerciseId,
        setNumber: setNumber,
      );
      return;
    }

    final android = AndroidNotificationDetails(
      'rest_countdown_v1',
      'Descanso en curso',
      channelDescription: 'Cuenta regresiva del descanso',
      importance: Importance.low,
      priority: Priority.low,
      playSound: false,
      enableVibration: false,
      autoCancel: true,
      onlyAlertOnce: true,
      showWhen: true,
      when: endsAtMs,
      usesChronometer: true,
      chronometerCountDown: true,
      visibility: NotificationVisibility.public,
      timeoutAfter: remaining,
      category: AndroidNotificationCategory.progress,
    );

    await _plugin.show(
      id: restCountdownNotificationId(sessionId, exerciseId, setNumber),
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: android,
        iOS: const DarwinNotificationDetails(
          presentAlert: false,
          presentSound: false,
          presentBadge: false,
        ),
      ),
      payload: payload,
    );
  }

  @override
  Future<void> cancelRestCountdown({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
  }) async {
    await initialize();
    await _plugin.cancel(
      id: restCountdownNotificationId(sessionId, exerciseId, setNumber),
    );
  }

  @override
  Future<void> scheduleRestCountdownAlert({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
    required int endsAtMs,
    required String body,
  }) async {
    await initialize();

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (!shouldScheduleRestAlert(endsAtMs: endsAtMs, nowMs: nowMs)) {
      return;
    }

    await _schedule(
      id: restAlertNotificationId(sessionId, exerciseId, setNumber),
      title: 'Descanso',
      body: body,
      scheduledAtMs: endsAtMs - 3000,
      payload: 'rest_timer',
      details: NotificationDetails(
        android: AndroidNotificationDetails(
          'rest_countdown_alert_v3',
          'Avisos de descanso',
          channelDescription: 'Avisos 3-2-1 antes de terminar el descanso',
          importance: Importance.high,
          priority: Priority.high,
          sound: const RawResourceAndroidNotificationSound(
            'rest_countdown_bell',
          ),
          playSound: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList(<int>[
            0,
            200,
            800,
            200,
            800,
            200,
          ]),
          autoCancel: true,
          onlyAlertOnce: true,
          timeoutAfter: 4000,
          visibility: NotificationVisibility.public,
          category: AndroidNotificationCategory.alarm,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
        ),
      ),
    );
  }

  @override
  Future<void> cancelRestCountdownAlert({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
  }) async {
    await initialize();
    await _plugin.cancel(
      id: restAlertNotificationId(sessionId, exerciseId, setNumber),
    );
  }

  @override
  Future<void> scheduleRestTimer({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
    required int endsAtMs,
  }) async {
    await initialize();

    await _schedule(
      id: restEndNotificationId(sessionId, exerciseId, setNumber),
      title: 'Descanso completado',
      body: 'Es hora de la siguiente serie.',
      scheduledAtMs: endsAtMs,
      payload: 'rest_timer',
      details: NotificationDetails(
        android: AndroidNotificationDetails(
          // Un canal nuevo es obligatorio: Android no permite cambiar el
          // sonido de un canal que ya existe en el dispositivo.
          'rest_timer_bell_v1',
          'Descanso',
          channelDescription: 'Campana al terminar el descanso de una serie',
          importance: Importance.high,
          priority: Priority.high,
          sound: const RawResourceAndroidNotificationSound('boxing_bell'),
          playSound: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList(<int>[0, 250, 150, 250]),
          timeoutAfter: 30000,
          visibility: NotificationVisibility.public,
          category: AndroidNotificationCategory.alarm,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  @override
  Future<void> cancelRestTimer({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
  }) async {
    await initialize();
    await _plugin.cancel(
      id: restEndNotificationId(sessionId, exerciseId, setNumber),
    );
    await cancelRestCountdown(
      sessionId: sessionId,
      exerciseId: exerciseId,
      setNumber: setNumber,
    );
    await cancelRestCountdownAlert(
      sessionId: sessionId,
      exerciseId: exerciseId,
      setNumber: setNumber,
    );
  }

  @override
  Future<void> cancelAll() async {
    await initialize();
    await _plugin.cancelAll();
  }

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required int scheduledAtMs,
    required String payload,
    required NotificationDetails details,
  }) async {
    final scheduledDate = tz.TZDateTime.from(
      DateTime.fromMillisecondsSinceEpoch(scheduledAtMs),
      tz.local,
    );

    Future<void> run(AndroidScheduleMode mode) {
      return _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: mode,
        payload: payload,
      );
    }

    try {
      await run(AndroidScheduleMode.exactAllowWhileIdle);
    } catch (_) {
      try {
        await run(AndroidScheduleMode.inexactAllowWhileIdle);
      } catch (_) {
        // Si el SO bloquea ambas, la app usa la reconciliación en foreground.
      }
    }
  }
}
