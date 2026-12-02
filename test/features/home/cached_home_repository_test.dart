import 'package:cr_pro/core/errors/app_error.dart';
import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/features/home/data/home_providers.dart';
import 'package:cr_pro/features/home/domain/home_insights.dart';
import 'package:flutter_test/flutter_test.dart';

import 'home_insights_test_helpers.dart';

void main() {
  final now = DateTime(2026, 11, 28, 12);

  test('la caché de 9:59 sigue vigente', () async {
    final cached = buildHomeInsights(
      title: 'Caché',
      loadedAt: now.subtract(const Duration(minutes: 9, seconds: 59)),
    );
    final inner = FakeHomeRepository(
      Ok(buildHomeInsights(title: 'Red', loadedAt: now)),
    );
    final repository = CachedHomeRepository(
      inner,
      FakeHomeInsightsCache({'user-1': cached}),
    );

    final result = await repository.fetchInsights(
      userId: 'user-1',
      weeklyGoal: 5,
      now: now,
    );

    final insights = (result as Ok<HomeInsights>).value;
    expect(insights.recentSessions.single.title, 'Caché');
    expect(insights.fromCache, isTrue);
    expect(inner.fetchCount, 0);
  });

  test('una caché de otra semana fuerza la red', () async {
    final cached = buildHomeInsights(
      title: 'Semana pasada',
      loadedAt: now,
      weekStart: DateTime(2026, 11, 16),
    );
    final fresh = buildHomeInsights(title: 'Semana actual', loadedAt: now);
    final inner = FakeHomeRepository(Ok(fresh));
    final repository = CachedHomeRepository(
      inner,
      FakeHomeInsightsCache({'user-1': cached}),
    );

    final result = await repository.fetchInsights(
      userId: 'user-1',
      weeklyGoal: 5,
      now: now,
    );

    expect(
      (result as Ok<HomeInsights>).value.recentSessions.single.title,
      'Semana actual',
    );
    expect(inner.fetchCount, 1);
  });

  test(
    'si la caché es de otra semana y la red falla, propaga el error',
    () async {
      final cached = buildHomeInsights(
        title: 'Semana pasada',
        loadedAt: now,
        weekStart: DateTime(2026, 11, 16),
      );
      final repository = CachedHomeRepository(
        FakeHomeRepository(const Failure(NetworkError())),
        FakeHomeInsightsCache({'user-1': cached}),
      );

      final result = await repository.fetchInsights(
        userId: 'user-1',
        weeklyGoal: 5,
        now: now,
      );

      expect(result, isA<Failure<HomeInsights>>());
    },
  );

  test('la caché de 10:01 expira y la red reemplaza la entrada', () async {
    final cached = buildHomeInsights(
      title: 'Caché vieja',
      loadedAt: now.subtract(const Duration(minutes: 10, seconds: 1)),
    );
    final fresh = buildHomeInsights(title: 'Red', loadedAt: now);
    final cache = FakeHomeInsightsCache({'user-1': cached});
    final inner = FakeHomeRepository(Ok(fresh));
    final repository = CachedHomeRepository(inner, cache);

    final result = await repository.fetchInsights(
      userId: 'user-1',
      weeklyGoal: 5,
      now: now,
    );

    expect(
      (result as Ok<HomeInsights>).value.recentSessions.single.title,
      'Red',
    );
    expect(inner.fetchCount, 1);
    expect(cache.entries['user-1']?.recentSessions.single.title, 'Red');
  });

  test('un fallo al leer la caché no impide la consulta de red', () async {
    final fresh = buildHomeInsights(title: 'Red', loadedAt: now);
    final cache = FakeHomeInsightsCache()..throwOnRead = true;
    final inner = FakeHomeRepository(Ok(fresh));
    final repository = CachedHomeRepository(inner, cache);

    final result = await repository.fetchInsights(
      userId: 'user-1',
      weeklyGoal: 5,
      now: now,
    );

    expect(
      (result as Ok<HomeInsights>).value.recentSessions.single.title,
      'Red',
    );
    expect(inner.fetchCount, 1);
    expect(cache.entries['user-1']?.recentSessions.single.title, 'Red');
  });

  test('un weeklyGoal distinto invalida la caché y fuerza la red', () async {
    final cached = buildHomeInsights(
      title: 'Caché con meta vieja',
      loadedAt: now,
      weeklyGoal: 4,
    );
    final fresh = buildHomeInsights(
      title: 'Red con meta nueva',
      loadedAt: now,
      weeklyGoal: 5,
    );
    final cache = FakeHomeInsightsCache({'user-1': cached});
    final inner = FakeHomeRepository(Ok(fresh));
    final repository = CachedHomeRepository(inner, cache);

    final result = await repository.fetchInsights(
      userId: 'user-1',
      weeklyGoal: 5,
      now: now,
    );

    final insights = (result as Ok<HomeInsights>).value;
    expect(insights.weeklyGoal, 5);
    expect(insights.recentSessions.single.title, 'Red con meta nueva');
    expect(inner.fetchCount, 1);
    expect(cache.entries['user-1']?.weeklyGoal, 5);
  });

  test('si la red falla, la caché stale usa el weeklyGoal actual', () async {
    final cached = buildHomeInsights(
      title: 'Caché con meta vieja',
      loadedAt: now.subtract(const Duration(minutes: 30)),
      weeklyGoal: 4,
    );
    final cache = FakeHomeInsightsCache({'user-1': cached});
    final inner = FakeHomeRepository(const Failure(NetworkError()));
    final repository = CachedHomeRepository(inner, cache);

    final result = await repository.fetchInsights(
      userId: 'user-1',
      weeklyGoal: 5,
      now: now,
    );

    final insights = (result as Ok<HomeInsights>).value;
    expect(insights.isStale, isTrue);
    expect(insights.weeklyGoal, 5);
    expect(insights.recentSessions.single.title, 'Caché con meta vieja');
  });

  test(
    'un fallo al escribir la caché no impide devolver los datos de red',
    () async {
      final fresh = buildHomeInsights(title: 'Red', loadedAt: now);
      final cache = FakeHomeInsightsCache()..throwOnWrite = true;
      final inner = FakeHomeRepository(Ok(fresh));
      final repository = CachedHomeRepository(inner, cache);

      final result = await repository.fetchInsights(
        userId: 'user-1',
        weeklyGoal: 5,
        now: now,
      );

      expect(
        (result as Ok<HomeInsights>).value.recentSessions.single.title,
        'Red',
      );
      expect(cache.entries, isEmpty);
    },
  );

  test(
    'una lectura de caché no invalida el write de un refresh en vuelo',
    () async {
      final cached = buildHomeInsights(title: 'Caché', loadedAt: now);
      final fresh = buildHomeInsights(title: 'Red', loadedAt: now);
      final cache = FakeHomeInsightsCache({'user-1': cached});
      final inner = FakeHomeRepository(Ok(fresh))..controlled = true;
      final repository = CachedHomeRepository(inner, cache);

      final refreshFuture = repository.fetchInsights(
        userId: 'user-1',
        weeklyGoal: 5,
        now: now,
        forceRefresh: true,
      );
      await Future<void>.delayed(Duration.zero);
      expect(inner.pending, hasLength(1));

      final cacheHit = await repository.fetchInsights(
        userId: 'user-1',
        weeklyGoal: 5,
        now: now,
      );
      expect(
        (cacheHit as Ok<HomeInsights>).value.recentSessions.single.title,
        'Caché',
      );

      inner.pending[0].complete(Ok(fresh));
      final refreshed = await refreshFuture;

      expect(
        (refreshed as Ok<HomeInsights>).value.recentSessions.single.title,
        'Red',
      );
      expect(cache.entries['user-1']?.recentSessions.single.title, 'Red');
    },
  );

  test('la caché se lee por usuario', () async {
    final cached = buildHomeInsights(title: 'De user-1', loadedAt: now);
    final fresh = buildHomeInsights(title: 'De user-2', loadedAt: now);
    final cache = FakeHomeInsightsCache({'user-1': cached});
    final inner = FakeHomeRepository(Ok(fresh));
    final repository = CachedHomeRepository(inner, cache);

    final first = await repository.fetchInsights(
      userId: 'user-1',
      weeklyGoal: 5,
      now: now,
    );
    expect(
      (first as Ok<HomeInsights>).value.recentSessions.single.title,
      'De user-1',
    );
    expect(inner.fetchCount, 0);

    final second = await repository.fetchInsights(
      userId: 'user-2',
      weeklyGoal: 5,
      now: now,
    );
    expect(
      (second as Ok<HomeInsights>).value.recentSessions.single.title,
      'De user-2',
    );
    expect(inner.fetchCount, 1);
    expect(cache.entries['user-1']?.recentSessions.single.title, 'De user-1');
    expect(cache.entries['user-2']?.recentSessions.single.title, 'De user-2');
  });
}
