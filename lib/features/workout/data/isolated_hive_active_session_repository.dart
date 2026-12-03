import 'package:hive_ce/hive.dart';

import '../domain/workout_models.dart';
import '../domain/workout_repository.dart';

class IsolatedHiveActiveSessionRepository implements ActiveSessionRepository {
  IsolatedHiveActiveSessionRepository(this._box);

  static const String _key = 'current';

  final IsolatedBox<dynamic>? _box;

  @override
  Stream<void> get changes =>
      _box?.watch(key: _key).map((_) {}) ?? const Stream<void>.empty();

  @override
  Future<ActiveSession?> load() async {
    final raw = await _box?.get(_key);
    if (raw is! Map) {
      return null;
    }

    try {
      return ActiveSession.fromMap(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(ActiveSession session) async {
    await _box?.put(_key, session.toMap());
  }

  @override
  Future<void> clear() async {
    await _box?.delete(_key);
  }
}
