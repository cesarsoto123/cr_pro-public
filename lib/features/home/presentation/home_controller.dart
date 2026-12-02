import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/result/result.dart';
import '../../auth/presentation/session_controller.dart';
import '../data/home_providers.dart';
import '../domain/home_insights.dart';

class HomeInsightsController extends AsyncNotifier<HomeInsights> {
  int _requestId = 0;
  bool _probing = false;

  @override
  Future<HomeInsights> build() async {
    // Invalida cualquier refresh en vuelo de una build/perfil anterior.
    final requestId = ++_requestId;

    final profile = ref.watch(sessionProvider).profile;
    if (profile == null) {
      throw const AuthError('No hay una sesión activa.');
    }

    final result = await ref
        .read(homeRepositoryProvider)
        .fetchInsights(
          userId: profile.id,
          weeklyGoal: profile.weeklyGoal,
          now: DateTime.now(),
        );

    final isStale =
        !ref.mounted ||
        requestId != _requestId ||
        ref.read(sessionProvider).profile?.id != profile.id;

    if (isStale) {
      // No publicar el resultado de una build obsoleta: si un refresh ya trajo
      // datos más nuevos, devolverlos para que Riverpod no los sobrescriba.
      return _latestInsights();
    }

    return switch (result) {
      Ok(value: final insights) => insights,
      Failure(error: final error) => throw error,
    };
  }

  /// Background connectivity check after opening from a fresh cache.
  ///
  /// The home UI invokes this once the cached data is on screen; if the probe
  /// fails, [refresh] keeps the data and marks it stale so the offline note
  /// appears without blocking the first paint.
  Future<void> probeCache() async {
    if (_probing) {
      return;
    }
    final current = state.value;
    if (current == null || !current.fromCache) {
      return;
    }
    _probing = true;
    try {
      await refresh();
    } finally {
      _probing = false;
    }
  }

  HomeInsights _latestInsights() {
    final current = state.value;
    if (current != null) {
      return current;
    }
    throw const UnexpectedError('La carga de home quedó obsoleta.');
  }

  Future<void> refresh() async {
    final profile = ref.read(sessionProvider).profile;
    if (profile == null) {
      state = AsyncError(
        const AuthError('No hay una sesión activa.'),
        StackTrace.current,
      );
      return;
    }

    final requestId = ++_requestId;
    final previous = state.value;
    final result = await ref
        .read(homeRepositoryProvider)
        .fetchInsights(
          userId: profile.id,
          weeklyGoal: profile.weeklyGoal,
          now: DateTime.now(),
          forceRefresh: true,
        );

    if (!ref.mounted ||
        requestId != _requestId ||
        ref.read(sessionProvider).profile?.id != profile.id) {
      return;
    }

    switch (result) {
      case Ok(value: final insights):
        state = AsyncData(insights);
      case Failure(error: final error):
        if (previous == null) {
          state = AsyncError(error, StackTrace.current);
        } else {
          state = AsyncData(
            previous.copyWith(isStale: true, weeklyGoal: profile.weeklyGoal),
          );
        }
    }
  }
}

final homeInsightsControllerProvider =
    AsyncNotifierProvider<HomeInsightsController, HomeInsights>(
      HomeInsightsController.new,
    );

/// Injectable clock for the resume card (tests can advance it explicitly).
final homeClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
