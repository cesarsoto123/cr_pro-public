import 'package:hive_ce/hive.dart';

import '../domain/workout_runtime_store.dart';

class IsolatedHiveWorkoutRuntimeStore implements WorkoutRuntimeStore {
  IsolatedHiveWorkoutRuntimeStore(this._box);

  static const String _foregroundKey = 'foreground';
  static const String _closedSessionKey = 'closedSessionId';

  final IsolatedBox<dynamic>? _box;

  @override
  Future<void> setForeground(bool value) async {
    await _box?.put(_foregroundKey, value);
  }

  @override
  Future<bool> readForeground() async {
    final value = await _box?.get(_foregroundKey);
    return value is bool ? value : true;
  }

  @override
  Future<void> markClosed(String sessionId) async {
    await _box?.put(_closedSessionKey, sessionId);
  }

  @override
  Future<String?> readClosedSessionId() async {
    final value = await _box?.get(_closedSessionKey);
    return value is String ? value : null;
  }
}
