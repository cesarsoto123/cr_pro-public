import 'package:hive_ce/hive.dart';

import '../domain/home_insights.dart';
import 'home_insights_mapper.dart';

abstract interface class HomeInsightsCache {
  Future<HomeInsights?> read(String userId);

  Future<void> write(String userId, HomeInsights insights);

  Future<void> clear(String userId);
}

class HiveHomeInsightsCache implements HomeInsightsCache {
  HiveHomeInsightsCache([this._box]);

  static const String boxName = 'home_insights_cache';

  final Box<dynamic>? _box;

  Box<dynamic>? get _openBox {
    if (_box != null) {
      return _box;
    }

    try {
      return Hive.isBoxOpen(boxName) ? Hive.box<dynamic>(boxName) : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<HomeInsights?> read(String userId) async {
    final box = _openBox;
    if (box == null || !box.isOpen) {
      return null;
    }

    try {
      final raw = box.get(userId);
      if (raw is! Map) {
        return null;
      }
      return HomeInsightsMapper.fromMap(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String userId, HomeInsights insights) async {
    final box = _openBox;
    if (box == null) {
      return;
    }

    try {
      await box.put(userId, HomeInsightsMapper.toMap(insights));
    } catch (_) {
      // La caché local es opcional; no debe bloquear el resultado de red.
    }
  }

  @override
  Future<void> clear(String userId) async {
    final box = _openBox;
    if (box == null) {
      return;
    }

    try {
      await box.delete(userId);
    } catch (_) {
      // La caché local es opcional.
    }
  }
}
