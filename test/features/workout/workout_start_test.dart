import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/core/errors/app_error.dart';
import 'package:cr_pro/core/services/notification_providers.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/routines/data/routine_providers.dart';
import 'package:cr_pro/features/routines/domain/routine_exercise.dart';
import 'package:cr_pro/features/routines/domain/routine_template.dart';
import 'package:cr_pro/features/workout/data/workout_providers.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/presentation/workout_controller.dart';
import 'package:cr_pro/features/workout/presentation/workout_start.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/fake_auth_repository.dart';
import '../routines/fake_routine_repository.dart';
import 'fake_active_session_repository.dart';
import 'fake_notification_scheduler.dart';

void main() {
  testWidgets('con una sesión activa la plantilla solo reanuda', (
    tester,
  ) async {
    final sessions = FakeActiveSessionRepository()
      ..session = ActiveSession(
        clientSessionId: 'active-session',
        title: 'Pierna',
        userId: 'user-1',
        startedAtMs: 1000,
        exercises: const [],
      );
    final env = await _pumpHelper(
      tester,
      sessions: sessions,
      routines: FakeRoutineRepository(templates: [_template('t1', 'Empuje')]),
    );

    await startWorkoutFromTemplate(env.context, env.ref, 't1');
    await tester.pumpAndSettle();

    expect(find.text('workout-screen'), findsOneWidget);
    expect(sessions.saveCount, 0);
    expect(sessions.session?.clientSessionId, 'active-session');
  });

  testWidgets('una plantilla inexistente muestra un SnackBar y no navega', (
    tester,
  ) async {
    final env = await _pumpHelper(tester);

    await startWorkoutFromTemplate(env.context, env.ref, 'missing');
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('No se encontró la plantilla.'), findsOneWidget);
    expect(find.text('workout-screen'), findsNothing);
    expect(env.sessions.saveCount, 0);
  });

  testWidgets('un fallo al preparar notificaciones muestra un SnackBar', (
    tester,
  ) async {
    final env = await _pumpHelper(
      tester,
      notifications: _ThrowingNotificationScheduler(),
    );

    await startFreestyleWorkout(env.context, env.ref);
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      find.text('No se pudo preparar las notificaciones.'),
      findsOneWidget,
    );
    expect(find.text('workout-screen'), findsNothing);
    expect(env.sessions.saveCount, 0);
  });

  testWidgets('openTrainModule abre el módulo cuando no hay sesión', (
    tester,
  ) async {
    final env = await _pumpHelper(tester);
    await env.ref.read(workoutProvider.future);

    openTrainModule(env.context, env.ref);
    await tester.pumpAndSettle();

    expect(find.text('train-start-screen'), findsOneWidget);
  });

  testWidgets('openTrainModule reanuda cuando hay sesión', (tester) async {
    final sessions = FakeActiveSessionRepository()
      ..session = ActiveSession(
        clientSessionId: 'active-session',
        title: 'Pierna',
        userId: 'user-1',
        startedAtMs: 1000,
        exercises: const [],
      );
    final env = await _pumpHelper(tester, sessions: sessions);
    await env.ref.read(workoutProvider.future);

    openTrainModule(env.context, env.ref);
    await tester.pumpAndSettle();

    expect(find.text('workout-screen'), findsOneWidget);
    expect(sessions.saveCount, 0);
  });

  testWidgets('dos inicios rápidos solo inician una sesión y una ruta', (
    tester,
  ) async {
    final routes = _RouteCounter();
    final env = await _pumpHelper(tester, observer: routes);

    await Future.wait([
      startFreestyleWorkout(env.context, env.ref),
      startFreestyleWorkout(env.context, env.ref),
    ]);
    await tester.pumpAndSettle();

    expect(env.sessions.saveCount, 1);
    expect(routes.pushes, 2); // host + a single workout route.
    expect(find.text('workout-screen'), findsOneWidget);
  });

  test('dos inicios simultáneos solo guardan una sesión', () async {
    final sessions = FakeActiveSessionRepository();
    final container = _container(sessions: sessions);
    addTearDown(container.dispose);

    final controller = container.read(workoutProvider.notifier);
    final results = await Future.wait([
      controller.startFreestyle(),
      controller.startFreestyle(),
    ]);

    expect(results.where((started) => started), hasLength(1));
    expect(sessions.saveCount, 1);
    expect(container.read(workoutProvider).value, isNotNull);
  });

  test('no inicia una sesión nueva sobre una activa', () async {
    final sessions = FakeActiveSessionRepository()
      ..session = ActiveSession(
        clientSessionId: 'active-session',
        title: 'Pierna',
        userId: 'user-1',
        startedAtMs: 1000,
        exercises: const [],
      );
    final container = _container(sessions: sessions);
    addTearDown(container.dispose);

    await container.read(workoutProvider.future);
    final started = await container
        .read(workoutProvider.notifier)
        .startFreestyle();

    expect(started, isFalse);
    expect(sessions.saveCount, 0);
    expect(sessions.session?.clientSessionId, 'active-session');
  });
}

ProviderContainer _container({
  required FakeActiveSessionRepository sessions,
  FakeNotificationScheduler? notifications,
}) {
  final auth = FakeAuthRepository(initialUserId: 'user-1');
  addTearDown(auth.dispose);
  return ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      activeSessionRepositoryProvider.overrideWithValue(sessions),
      notificationSchedulerProvider.overrideWithValue(
        notifications ?? FakeNotificationScheduler(),
      ),
      authRepositoryProvider.overrideWithValue(auth),
    ],
  );
}

Future<_HelperEnv> _pumpHelper(
  WidgetTester tester, {
  FakeRoutineRepository? routines,
  FakeActiveSessionRepository? sessions,
  FakeNotificationScheduler? notifications,
  NavigatorObserver? observer,
}) async {
  final sessionsRepo = sessions ?? FakeActiveSessionRepository();
  final routinesRepo = routines ?? FakeRoutineRepository();
  final auth = FakeAuthRepository(initialUserId: 'user-1');
  addTearDown(auth.dispose);
  late BuildContext hostContext;
  late WidgetRef hostRef;

  final router = GoRouter(
    initialLocation: '/host',
    observers: [?observer],
    routes: [
      GoRoute(
        path: '/host',
        builder: (_, _) => _HelperHost(
          onReady: (context, ref) {
            hostContext = context;
            hostRef = ref;
          },
        ),
      ),
      GoRoute(
        path: '/workout',
        builder: (_, _) => const Scaffold(body: Text('workout-screen')),
      ),
      GoRoute(
        path: '/workout/start',
        builder: (_, _) => const Scaffold(body: Text('train-start-screen')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        routineRepositoryProvider.overrideWithValue(routinesRepo),
        activeSessionRepositoryProvider.overrideWithValue(sessionsRepo),
        notificationSchedulerProvider.overrideWithValue(
          notifications ?? FakeNotificationScheduler(),
        ),
        authRepositoryProvider.overrideWithValue(auth),
      ],
      child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();

  return _HelperEnv(
    context: hostContext,
    ref: hostRef,
    router: router,
    sessions: sessionsRepo,
  );
}

class _HelperEnv {
  const _HelperEnv({
    required this.context,
    required this.ref,
    required this.router,
    required this.sessions,
  });

  final BuildContext context;
  final WidgetRef ref;
  final GoRouter router;
  final FakeActiveSessionRepository sessions;
}

class _HelperHost extends ConsumerWidget {
  const _HelperHost({required this.onReady});

  final void Function(BuildContext context, WidgetRef ref) onReady;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    onReady(context, ref);
    return const Scaffold(body: Text('helper-host'));
  }
}

class _ThrowingNotificationScheduler extends FakeNotificationScheduler {
  @override
  Future<void> initialize() async {
    throw const UnexpectedError('No se pudo preparar las notificaciones.');
  }
}

class _RouteCounter extends NavigatorObserver {
  int pushes = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushes++;
    super.didPush(route, previousRoute);
  }
}

RoutineTemplate _template(String id, String title) {
  return RoutineTemplate(
    id: id,
    title: title,
    updatedAt: DateTime(2026, 11, 28),
    exercises: const [
      RoutineExercise(
        exerciseId: 'ex-1',
        exerciseName: 'Press de banca',
        sortOrder: 1,
        sets: [],
      ),
    ],
  );
}
