import 'package:cr_pro/features/workout/domain/workout_runtime_store.dart';

class FakeWorkoutRuntimeStore implements WorkoutRuntimeStore {
  bool foreground = true;
  String? closedSessionId;

  @override
  Future<void> setForeground(bool value) async {
    foreground = value;
  }

  @override
  Future<bool> readForeground() async => foreground;

  @override
  Future<void> markClosed(String sessionId) async {
    closedSessionId = sessionId;
  }

  @override
  Future<String?> readClosedSessionId() async => closedSessionId;
}
