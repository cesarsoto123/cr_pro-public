import 'package:hive_ce/hive.dart';

import '../domain/workout_models.dart';

class GhostCache {
  GhostCache(this._box);

  final Box<dynamic>? _box;

  List<GhostSet>? read(String exerciseId) {
    final box = _box;
    if (box == null) {
      return null;
    }

    final raw = box.get('ghost_$exerciseId');
    if (raw is! List) {
      return null;
    }

    try {
      return raw
          .whereType<Map>()
          .map((item) => GhostSet.fromMap(Map<String, dynamic>.from(item)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String exerciseId, List<GhostSet> sets) async {
    final box = _box;
    if (box == null) {
      return;
    }

    await box.put('ghost_$exerciseId', sets.map((set) => set.toMap()).toList());
  }

  Future<void> clear() async {
    final box = _box;
    if (box == null) {
      return;
    }
    await box.clear();
  }
}
