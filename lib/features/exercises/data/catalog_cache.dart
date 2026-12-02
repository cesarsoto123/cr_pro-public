import 'package:hive_ce/hive.dart';

import '../domain/exercise.dart';
import 'exercise_mapper.dart';

class CatalogCache {
  CatalogCache(this._box);

  static const String _key = 'exercises_v1';

  final Box<dynamic>? _box;

  List<Exercise>? read() {
    final box = _box;
    if (box == null) {
      return null;
    }

    final raw = box.get(_key);
    if (raw is! List) {
      return null;
    }

    try {
      return raw
          .whereType<Map>()
          .map(
            (item) => ExerciseMapper.fromMap(Map<String, dynamic>.from(item)),
          )
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> write(List<Exercise> exercises) async {
    final box = _box;
    if (box == null) {
      return;
    }

    await box.put(_key, exercises.map(ExerciseMapper.toMap).toList());
  }

  Future<void> clear() async {
    final box = _box;
    if (box == null) {
      return;
    }
    await box.delete(_key);
  }
}
