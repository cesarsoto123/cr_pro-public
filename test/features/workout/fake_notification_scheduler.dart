import 'package:cr_pro/core/services/notification_service.dart';

class FakeNotificationScheduler implements NotificationScheduler {
  final List<({String exerciseId, int setNumber, int endsAtMs})> scheduled = [];
  final List<({String exerciseId, int setNumber})> cancelled = [];
  bool cancelAllCalled = false;
  bool permissionRequested = false;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async {
    permissionRequested = true;
    return true;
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
    cancelled.add((exerciseId: exerciseId, setNumber: setNumber));
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalled = true;
  }
}
