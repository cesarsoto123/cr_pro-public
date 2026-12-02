import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

abstract interface class NotificationScheduler {
  Future<void> initialize();

  Future<bool> requestPermission();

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
  LocalNotificationScheduler({this.onNotificationTap});

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  final NotificationTapCallback? onNotificationTap;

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
  Future<void> scheduleRestTimer({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
    required int endsAtMs,
  }) async {
    await initialize();

    final scheduledDate = tz.TZDateTime.from(
      DateTime.fromMillisecondsSinceEpoch(endsAtMs),
      tz.local,
    );

    try {
      await _plugin.zonedSchedule(
        id: _idFor(sessionId, exerciseId, setNumber),
        title: 'Descanso completado',
        body: 'Es hora de la siguiente serie.',
        scheduledDate: scheduledDate,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'rest_timer',
            'Descanso',
            channelDescription: 'Aviso al terminar el descanso de una serie',
            importance: Importance.high,
            priority: Priority.high,
            playSound: true,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: 'rest_timer',
      );
    } catch (_) {
      // Si el SO bloquea alarmas exactas, la app usa el fallback en foreground.
    }
  }

  @override
  Future<void> cancelRestTimer({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
  }) async {
    await initialize();
    await _plugin.cancel(id: _idFor(sessionId, exerciseId, setNumber));
  }

  @override
  Future<void> cancelAll() async {
    await initialize();
    await _plugin.cancelAll();
  }

  int _idFor(String sessionId, String exerciseId, int setNumber) {
    return Object.hash(sessionId, exerciseId, setNumber) & 0x7fffffff;
  }
}
