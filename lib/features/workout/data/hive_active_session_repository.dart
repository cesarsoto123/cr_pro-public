import 'package:hive_ce/hive.dart';

import '../domain/workout_models.dart';
import '../domain/workout_repository.dart';

class HiveActiveSessionRepository implements ActiveSessionRepository {
  HiveActiveSessionRepository(this._box);

  static const String _key = 'current';

  final Box<dynamic>? _box;

  @override
  Future<ActiveSession?> load() async {
    final box = _box;
    if (box == null) {
      return null;
    }

    final raw = box.get(_key);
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
