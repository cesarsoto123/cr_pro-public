import 'package:cr_pro/core/errors/app_error.dart';
import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/domain/user_profile.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/auth/presentation/session_controller.dart';
import 'package:cr_pro/features/home/data/home_providers.dart';
import 'package:cr_pro/features/home/presentation/home_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth_repository.dart';
import 'home_insights_test_helpers.dart';

const UserProfile _profile = UserProfile(
  id: 'user-1',
  email: 'cliente@example.com',
  displayName: 'Cliente Demo',
  role: UserRole.client,
  preferredUnit: WeightUnit.kg,
  isActive: true,
  weeklyGoal: 5,
);

void main() {
  late FakeAuthRepository auth;

  setUp(() {
    auth = FakeAuthRepository(profile: _profile, initialUserId: _profile.id);
    addTearDown(auth.dispose);
  });

  test('devuelve la caché al instante y refresh fuerza la red', () async {
    final cached = buildHomeInsights(
      title: 'Caché',
      loadedAt: DateTime.now(),
      weeklyGoal: _profile.weeklyGoal,
    );
    final fresh = buildHomeInsights(
      title: 'Fresco',
      loadedAt: DateTime.now().add(const Duration(seconds: 5)),
      weeklyGoal: _profile.weeklyGoal,
    );
    final cache = FakeHomeInsightsCache({_profile.id: cached});
    final repository = FakeHomeRepository(Ok(fresh));
    final container = _container(
      auth: auth,
      repository: repository,
      cache: cache,
    );
    addTearDown(container.dispose);

    await _waitForProfile(container);

    final initial = await container.read(homeInsightsControllerProvider.future);
    expect(initial.recentSessions.single.title, 'Caché');
    expect(initial.loadedAt, cached.loadedAt);
    expect(repository.fetchCount, 0);

    await container.read(homeInsightsControllerProvider.notifier).refresh();

    final state = container.read(homeInsightsControllerProvider);
    expect(state.value?.recentSessions.single.title, 'Fresco');
    expect(state.value?.loadedAt, fresh.loadedAt);
    expect(repository.fetchCount, 1);
    expect(repository.lastForceRefresh, isTrue);
    expect(repository.lastUserId, _profile.id);
    expect(repository.lastWeeklyGoal, _profile.weeklyGoal);
    expect(cache.entries[_profile.id]?.recentSessions.single.title, 'Fresco');
  });

  test(
    'un fallo de red con caché devuelve la caché marcada como stale',
    () async {
      final cached = buildHomeInsights(
        title: 'Caché vieja',
        loadedAt: DateTime.now().subtract(const Duration(minutes: 30)),
        weeklyGoal: _profile.weeklyGoal,
      );
      final cache = FakeHomeInsightsCache({_profile.id: cached});
      final repository = FakeHomeRepository(const Failure(NetworkError()));
      final container = _container(
        auth: auth,
        repository: repository,
        cache: cache,
      );
      addTearDown(container.dispose);

      await _waitForProfile(container);

      final initial = await container.read(
        homeInsightsControllerProvider.future,
      );

      expect(initial.recentSessions.single.title, 'Caché vieja');
      expect(initial.loadedAt, cached.loadedAt);
      expect(initial.isStale, isTrue);
      expect(repository.fetchCount, 1);
      expect(cache.entries[_profile.id]?.isStale, isFalse);
    },
  );

  test('sin caché propaga el error de red', () async {
    final cache = FakeHomeInsightsCache();
    final repository = FakeHomeRepository(const Failure(NetworkError()));
    final container = _container(
      auth: auth,
      repository: repository,
      cache: cache,
    );
    addTearDown(container.dispose);

    await _waitForProfile(container);

    await expectLater(
      container.read(homeInsightsControllerProvider.future),
      throwsA(isA<NetworkError>()),
    );

    final state = container.read(homeInsightsControllerProvider);
    expect(state.hasError, isTrue);
    expect(state.error, isA<NetworkError>());
    expect(repository.fetchCount, 1);
  });

  test('refresh conserva los datos previos si la red falla', () async {
    final fresh = buildHomeInsights(
      title: 'Fresco',
      loadedAt: DateTime.now(),
      weeklyGoal: _profile.weeklyGoal,
    );
    final cache = FakeHomeInsightsCache();
    final repository = FakeHomeRepository(Ok(fresh));
    final container = _container(
      auth: auth,
      repository: repository,
      cache: cache,
    );
    addTearDown(container.dispose);

    await _waitForProfile(container);

    final initial = await container.read(homeInsightsControllerProvider.future);
    expect(initial.recentSessions.single.title, 'Fresco');

    repository.result = const Failure(NetworkError());
    await container.read(homeInsightsControllerProvider.notifier).refresh();

    final state = container.read(homeInsightsControllerProvider);
    expect(state.value?.recentSessions.single.title, 'Fresco');
    expect(state.value?.isStale, isTrue);
    expect(repository.fetchCount, 2);
  });

  test(
    'dos refresh solapados no se pisan: gana la respuesta más nueva',
    () async {
      final cached = buildHomeInsights(
        title: 'Caché',
        loadedAt: DateTime.now(),
        weeklyGoal: _profile.weeklyGoal,
      );
      final cache = FakeHomeInsightsCache({_profile.id: cached});
      final repository = FakeHomeRepository(Ok(cached))..controlled = true;
      final container = _container(
        auth: auth,
        repository: repository,
        cache: cache,
      );
      addTearDown(container.dispose);

      await _waitForProfile(container);

      final initial = await container.read(
        homeInsightsControllerProvider.future,
      );
      expect(initial.recentSessions.single.title, 'Caché');

      final controller = container.read(
        homeInsightsControllerProvider.notifier,
      );
      final firstRefresh = controller.refresh();
      final secondRefresh = controller.refresh();
      await Future<void>.delayed(Duration.zero);
      expect(repository.pending, hasLength(2));

      final newer = buildHomeInsights(
        title: 'Nueva',
        loadedAt: DateTime.now().add(const Duration(seconds: 2)),
        weeklyGoal: _profile.weeklyGoal,
      );
      final older = buildHomeInsights(
        title: 'Vieja',
        loadedAt: DateTime.now().add(const Duration(seconds: 1)),
        weeklyGoal: _profile.weeklyGoal,
      );

      repository.pending[1].complete(Ok(newer));
      await secondRefresh;

      repository.pending[0].complete(Ok(older));
      await firstRefresh;

      expect(
        container
            .read(homeInsightsControllerProvider)
            .value
            ?.recentSessions
            .single
            .title,
        'Nueva',
      );
      expect(cache.entries[_profile.id]?.recentSessions.single.title, 'Nueva');
    },
  );

  test(
    'una build lenta no pisa el resultado de un refresh más nuevo',
    () async {
      final older = buildHomeInsights(
        title: 'Build vieja',
        loadedAt: DateTime.now().add(const Duration(seconds: 1)),
        weeklyGoal: _profile.weeklyGoal,
      );
      final newer = buildHomeInsights(
        title: 'Refresh nueva',
        loadedAt: DateTime.now().add(const Duration(seconds: 2)),
        weeklyGoal: _profile.weeklyGoal,
      );
      final cache = FakeHomeInsightsCache();
      final repository = FakeHomeRepository(Ok(older))..controlled = true;
      final container = _container(
        auth: auth,
        repository: repository,
        cache: cache,
      );
      addTearDown(container.dispose);

      await _waitForProfile(container);

      final subscription = container.listen(
        homeInsightsControllerProvider,
        (_, _) {},
        onError: (_, _) {},
      );
      addTearDown(subscription.close);

      final buildFuture = container.read(homeInsightsControllerProvider.future);
      await Future<void>.delayed(Duration.zero);
      expect(repository.pending, hasLength(1));

      final controller = container.read(
        homeInsightsControllerProvider.notifier,
      );
      final refreshFuture = controller.refresh();
      await Future<void>.delayed(Duration.zero);
      expect(repository.pending, hasLength(2));

      repository.pending[1].complete(Ok(newer));
      await refreshFuture;
      expect(
        container
            .read(homeInsightsControllerProvider)
            .value
            ?.recentSessions
            .single
            .title,
        'Refresh nueva',
      );

      repository.pending[0].complete(Ok(older));
      await Future<void>.delayed(Duration.zero);
      final buildResult = await buildFuture;
      await Future<void>.delayed(Duration.zero);

      expect(buildResult.recentSessions.single.title, 'Refresh nueva');
      expect(
        container
            .read(homeInsightsControllerProvider)
            .value
            ?.recentSessions
            .single
            .title,
        'Refresh nueva',
      );
      expect(
        cache.entries[_profile.id]?.recentSessions.single.title,
        'Refresh nueva',
      );
    },
  );

  test('probeCache marca la caché offline si la red falla', () async {
    final cached = buildHomeInsights(
      title: 'Caché',
      loadedAt: DateTime.now(),
      weeklyGoal: _profile.weeklyGoal,
    );
    final cache = FakeHomeInsightsCache({_profile.id: cached});
    final repository = FakeHomeRepository(const Failure(NetworkError()));
    final container = _container(
      auth: auth,
      repository: repository,
      cache: cache,
    );
    addTearDown(container.dispose);

    await _waitForProfile(container);

    final initial = await container.read(homeInsightsControllerProvider.future);
    expect(initial.recentSessions.single.title, 'Caché');
    expect(initial.fromCache, isTrue);
    expect(initial.isStale, isFalse);

    await container.read(homeInsightsControllerProvider.notifier).probeCache();

    final state = container.read(homeInsightsControllerProvider).value;
    expect(state?.recentSessions.single.title, 'Caché');
    expect(state?.isStale, isTrue);
    expect(repository.fetchCount, 1);
  });

  test('sin perfil lanza AuthError', () async {
    final unauthenticated = FakeAuthRepository();
    addTearDown(unauthenticated.dispose);

    final cache = FakeHomeInsightsCache();
    final repository = FakeHomeRepository(
      Ok(
        buildHomeInsights(
          title: 'Fresco',
          loadedAt: DateTime.now(),
          weeklyGoal: _profile.weeklyGoal,
        ),
      ),
    );
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(unauthenticated),
        homeRepositoryProvider.overrideWithValue(
          CachedHomeRepository(repository, cache),
        ),
        homeInsightsCacheProvider.overrideWithValue(cache),
      ],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(homeInsightsControllerProvider.future),
      throwsA(isA<AuthError>()),
    );
    expect(repository.fetchCount, 0);
  });
}

ProviderContainer _container({
  required FakeAuthRepository auth,
  required FakeHomeRepository repository,
  required FakeHomeInsightsCache cache,
}) {
  return ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      homeRepositoryProvider.overrideWithValue(
        CachedHomeRepository(repository, cache),
      ),
      homeInsightsCacheProvider.overrideWithValue(cache),
    ],
    retry: (_, _) => null,
  );
}

Future<void> _waitForProfile(ProviderContainer container) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (container.read(sessionProvider).profile != null) {
      return;
    }
    await Future<void>.delayed(Duration.zero);
  }
  fail('El perfil de la sesión no se cargó.');
}
