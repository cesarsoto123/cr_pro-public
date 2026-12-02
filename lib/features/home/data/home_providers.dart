import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/supabase_client_provider.dart';
import '../../../core/result/result.dart';
import '../../routines/data/routine_providers.dart';
import '../domain/home_insights.dart';
import '../domain/home_repository.dart';
import 'home_insights_cache.dart';
import 'supabase_home_repository.dart';

class CachedHomeRepository implements HomeRepository {
  CachedHomeRepository(this._inner, this._cache);

  static const Duration cacheTtl = Duration(minutes: 10);

  final HomeRepository _inner;
  final HomeInsightsCache _cache;
  final Map<String, int> _lastRequestIds = {};

  @override
  Future<Result<HomeInsights>> fetchInsights({
    required String userId,
    required int weeklyGoal,
    required DateTime now,
    bool forceRefresh = false,
  }) async {
    HomeInsights? cached;
    try {
      cached = await _cache.read(userId);
    } catch (_) {
      // Un fallo de la caché no debe impedir consultar la red.
      cached = null;
    }

    final currentWeekStart = _startOfWeek(now.toLocal());
    final cachedSameWeek =
        cached != null && _isSameDay(cached.weekStart, currentWeekStart);

    // Una entrada con otro weeklyGoal o de otra semana se considera inválida;
    // se reemplaza con la siguiente consulta de red. Task 15 también limpia la
    // caché al guardar.
    if (!forceRefresh &&
        cached != null &&
        cached.weeklyGoal == weeklyGoal &&
        cachedSameWeek &&
        now.difference(cached.loadedAt) < cacheTtl) {
      return Ok(cached.copyWith(fromCache: true));
    }

    // Solo una consulta de red participa en la secuencia de escritura; una
    // lectura de caché no debe invalidar el write de un refresh en vuelo.
    final requestId = (_lastRequestIds[userId] ?? 0) + 1;
    _lastRequestIds[userId] = requestId;

    final result = await _inner.fetchInsights(
      userId: userId,
      weeklyGoal: weeklyGoal,
      now: now,
      forceRefresh: forceRefresh,
    );

    switch (result) {
      case Ok(value: final insights):
        if (requestId == _lastRequestIds[userId]) {
          try {
            await _cache.write(userId, insights);
          } catch (_) {
            // La caché local es opcional; el resultado de red es válido.
          }
        }
        return Ok(insights);
      case Failure(error: final error):
        if (cached != null && cachedSameWeek) {
          return Ok(
            cached.copyWith(
              isStale: true,
              weeklyGoal: weeklyGoal,
              fromCache: true,
            ),
          );
        }
        return Failure(error);
    }
  }

  static DateTime _startOfWeek(DateTime local) {
    return DateTime(
      local.year,
      local.month,
      local.day - (local.weekday - DateTime.monday),
    );
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

final homeInsightsCacheProvider = Provider<HomeInsightsCache>((ref) {
  return HiveHomeInsightsCache();
});

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  return CachedHomeRepository(
    SupabaseHomeRepository(
      ref.watch(supabaseClientProvider),
      ref.watch(routineRepositoryProvider),
    ),
    ref.watch(homeInsightsCacheProvider),
  );
});
