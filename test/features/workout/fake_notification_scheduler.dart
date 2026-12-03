import 'package:cr_pro/core/services/notification_service.dart';

class FakeNotificationScheduler implements NotificationScheduler {
  final List<({String exerciseId, int setNumber, int endsAtMs})> scheduled = [];
  final List<({String exerciseId, int setNumber})> cancelled = [];
  final List<({String title, String body, bool actionOpensApp})> ongoingShown =
      [];
  int ongoingCancelledCount = 0;
  final List<({String exerciseId, int setNumber, int endsAtMs})>
  restCountdownShown = [];
  final List<({String exerciseId, int setNumber})> restCountdownCancelled = [];
  final List<({String exerciseId, int setNumber, int endsAtMs})>
  alertsScheduled = [];
  final List<({String exerciseId, int setNumber})> alertsCancelled = [];
  bool cancelAllCalled = false;
  bool permissionRequested = false;
  bool permissionResult = true;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async {
    permissionRequested = true;
    return permissionResult;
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
    ongoingShown.add((
      title: title,
      body: body,
      actionOpensApp: actionOpensApp,
    ));
  }

  @override
  Future<void> cancelWorkoutOngoing() async {
    ongoingCancelledCount++;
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
    restCountdownShown.add((
      exerciseId: exerciseId,
      setNumber: setNumber,
      endsAtMs: endsAtMs,
    ));
  }

  @override
  Future<void> cancelRestCountdown({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
  }) async {
    restCountdownCancelled.add((exerciseId: exerciseId, setNumber: setNumber));
  }

  @override
  Future<void> scheduleRestCountdownAlert({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
    required int endsAtMs,
    required String body,
  }) async {
    alertsScheduled.add((
      exerciseId: exerciseId,
      setNumber: setNumber,
      endsAtMs: endsAtMs,
    ));
  }

  @override
  Future<void> cancelRestCountdownAlert({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
  }) async {
    alertsCancelled.add((exerciseId: exerciseId, setNumber: setNumber));
  }

  @override
  Future<void> scheduleRestTimer({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
    required int endsAtMs,
  }) async {
    scheduled.add((
      exerciseId: exerciseId,
      setNumber: setNumber,
      endsAtMs: endsAtMs,
    ));
  }

  @override
  Future<void> cancelRestTimer({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
  }) async {
    final ref = (exerciseId: exerciseId, setNumber: setNumber);
    cancelled.add(ref);
    restCountdownCancelled.add(ref);
    alertsCancelled.add(ref);
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalled = true;
  }
}
