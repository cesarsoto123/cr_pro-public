import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/core/errors/app_error.dart';
import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/core/services/notification_providers.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/home/domain/home_insights.dart';
import 'package:cr_pro/features/home/presentation/home_controller.dart';
import 'package:cr_pro/features/routines/data/routine_providers.dart';
import 'package:cr_pro/features/routines/domain/routine_exercise.dart';
import 'package:cr_pro/features/routines/domain/routine_template.dart';
import 'package:cr_pro/features/routines/domain/routine_template_summary.dart';
import 'package:cr_pro/features/workout/data/workout_providers.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/presentation/start_workout_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/fake_auth_repository.dart';
import '../routines/fake_routine_repository.dart';
import 'fake_active_session_repository.dart';
import 'fake_notification_scheduler.dart';

void main() {
  testWidgets('sin sesión muestra Siguiente, Elegir plantilla y Sesión vacía', (
    tester,
  ) async {
    final app = _TestApp(
      routines: FakeRoutineRepository(
        templates: [_template('t1', 'Empuje'), _template('t2', 'Tirón')],
      ),
      sessions: FakeActiveSessionRepository(),
    );

    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(find.text('Entrenar'), findsOneWidget);
    expect(find.text('Siguiente'), findsOneWidget);
    expect(find.text('Elegir plantilla'), findsOneWidget);
    expect(find.text('Sesión vacía'), findsOneWidget);
    expect(find.byKey(const Key('start_suggested')), findsOneWidget);
    expect(find.byKey(const Key('start_template_t1')), findsOneWidget);
    expect(find.byKey(const Key('start_template_t2')), findsOneWidget);
    expect(find.byKey(const Key('start_freestyle')), findsOneWidget);
    expect(find.text('Reanudar'), findsNothing);
  });

  testWidgets('tocar Sesión vacía inicia una sesión libre y navega', (
    tester,
  ) async {
    final app = _TestApp(
      routines: FakeRoutineRepository(templates: [_template('t1', 'Empuje')]),
      sessions: FakeActiveSessionRepository(),
    );

    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('start_freestyle')));
    await tester.tap(find.byKey(const Key('start_freestyle')));
    await tester.pumpAndSettle();

    expect(app.sessions.session, isNotNull);
    expect(app.sessions.session?.title, 'Entrenamiento libre');
    expect(app.notifications.permissionRequested, isTrue);
    expect(find.text('workout-screen'), findsOneWidget);
  });

  testWidgets('tocar una plantilla la inicia y navega a /workout', (
    tester,
  ) async {
    final app = _TestApp(
      routines: FakeRoutineRepository(
        templates: [_template('t1', 'Empuje'), _template('t2', 'Tirón')],
      ),
      sessions: FakeActiveSessionRepository(),
    );

    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('start_template_t1')));
    await tester.tap(find.byKey(const Key('start_template_t1')));
    await tester.pumpAndSettle();

    expect(app.sessions.session, isNotNull);
    expect(app.sessions.session?.routineId, 't1');
    expect(app.sessions.session?.title, 'Empuje');
    expect(find.text('workout-screen'), findsOneWidget);
  });

  testWidgets('con sesión activa muestra Reanudar y oculta las tres opciones', (
    tester,
  ) async {
    final sessions = FakeActiveSessionRepository()
      ..session = ActiveSession(
        clientSessionId: 'active-session',
        title: 'Pierna',
        userId: 'user-1',
        startedAtMs: DateTime(2026, 11, 29, 9).millisecondsSinceEpoch,
        exercises: const [],
      );
    final app = _TestApp(
      routines: FakeRoutineRepository(templates: [_template('t1', 'Empuje')]),
      sessions: sessions,
    );

    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(find.text('Reanudar'), findsOneWidget);
    expect(find.text('Pierna'), findsOneWidget);
    expect(find.byKey(const Key('start_suggested')), findsNothing);
    expect(find.byKey(const Key('start_template_t1')), findsNothing);
    expect(find.byKey(const Key('start_freestyle')), findsNothing);
    expect(find.text('Elegir plantilla'), findsNothing);
    expect(find.text('Sesión vacía'), findsNothing);

    await tester.tap(find.text('Reanudar'));
    await tester.pumpAndSettle();

    expect(find.text('workout-screen'), findsOneWidget);
    expect(sessions.session?.clientSessionId, 'active-session');
  });

  testWidgets('sin plantillas muestra Crear primera rutina y Sesión vacía', (
    tester,
  ) async {
    final app = _TestApp(
      routines: FakeRoutineRepository(),
      sessions: FakeActiveSessionRepository(),
    );

    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(find.text('Crear primera rutina'), findsOneWidget);
    expect(find.text('Sesión vacía'), findsOneWidget);
    expect(find.byKey(const Key('start_freestyle')), findsOneWidget);
    expect(find.byKey(const Key('start_suggested')), findsNothing);
    expect(find.text('Elegir plantilla'), findsNothing);

    await tester.tap(find.text('Crear primera rutina'));
    await tester.pumpAndSettle();

    expect(find.text('template-new'), findsOneWidget);
  });

  testWidgets('la tarjeta Siguiente cae en la primera plantilla', (
    tester,
  ) async {
    final app = _TestApp(
      routines: FakeRoutineRepository(
        templates: [
          _template('t1', 'Empuje', updatedAt: DateTime(2026, 11, 28)),
          _template('t2', 'Tirón', updatedAt: DateTime(2026, 11, 27)),
        ],
      ),
      sessions: FakeActiveSessionRepository(),
      insights: _insights(),
    );

    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const Key('suggested_card')),
        matching: find.text('Empuje'),
      ),
      findsOneWidget,
    );

    await tester.ensureVisible(find.byKey(const Key('start_suggested')));
    await tester.tap(find.byKey(const Key('start_suggested')));
    await tester.pumpAndSettle();

    expect(app.sessions.session?.routineId, 't1');
    expect(find.text('workout-screen'), findsOneWidget);
  });

  testWidgets('la tarjeta Siguiente usa la rutina de home insights', (
    tester,
  ) async {
    final app = _TestApp(
      routines: FakeRoutineRepository(
        templates: [
          _template('t1', 'Empuje', updatedAt: DateTime(2026, 11, 28)),
          _template('t2', 'Tirón', updatedAt: DateTime(2026, 11, 27)),
        ],
      ),
      sessions: FakeActiveSessionRepository(),
      insights: _insights(
        nextRoutine: const NextRoutine(
          id: 't2',
          title: 'Tirón',
          exerciseCount: 4,
        ),
      ),
    );

    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const Key('suggested_card')),
        matching: find.text('Tirón'),
      ),
      findsOneWidget,
    );

    await tester.ensureVisible(find.byKey(const Key('start_suggested')));
    await tester.tap(find.byKey(const Key('start_suggested')));
    await tester.pumpAndSettle();

    expect(app.sessions.session?.routineId, 't2');
    expect(find.text('workout-screen'), findsOneWidget);
  });

  testWidgets('una sugerencia obsoleta cae en la primera plantilla', (
    tester,
  ) async {
    final app = _TestApp(
      routines: FakeRoutineRepository(
        templates: [
          _template('t1', 'Empuje', updatedAt: DateTime(2026, 11, 28)),
          _template('t2', 'Tirón', updatedAt: DateTime(2026, 11, 27)),
        ],
      ),
      sessions: FakeActiveSessionRepository(),
      insights: _insights(
        nextRoutine: const NextRoutine(
          id: 'routine-deleted',
          title: 'Rutina borrada',
          exerciseCount: 9,
        ),
      ),
    );

    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const Key('suggested_card')),
        matching: find.text('Empuje'),
      ),
      findsOneWidget,
    );
    expect(find.text('Rutina borrada'), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('start_suggested')));
    await tester.tap(find.byKey(const Key('start_suggested')));
    await tester.pumpAndSettle();

    expect(app.sessions.session?.routineId, 't1');
    expect(find.text('workout-screen'), findsOneWidget);
  });

  testWidgets('trata un error de sesión como un estado recuperable', (
    tester,
  ) async {
    final app = _TestApp(
      routines: FakeRoutineRepository(templates: [_template('t1', 'Empuje')]),
      sessions: _FailingActiveSessionRepository(),
    );

    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(find.text('No pudimos cargar tu sesión'), findsOneWidget);
    expect(find.text('No se pudo leer la sesión.'), findsOneWidget);
    expect(find.byKey(const Key('retry_workout')), findsOneWidget);
    expect(find.byKey(const Key('start_freestyle')), findsNothing);
    expect(find.byKey(const Key('start_suggested')), findsNothing);
  });

  testWidgets('atrás vuelve a home sin salir de la app', (tester) async {
    final app = _TestApp(
      routines: FakeRoutineRepository(templates: [_template('t1', 'Empuje')]),
      sessions: FakeActiveSessionRepository(),
    );

    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('home-screen'), findsOneWidget);
  });

  testWidgets('muestra el error de plantillas y permite reintentar', (
    tester,
  ) async {
    final routines = _FailingRoutineRepository(
      templates: [_template('t1', 'Empuje')],
    );
    final app = _TestApp(
      routines: routines,
      sessions: FakeActiveSessionRepository(),
    );

    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();

    expect(find.text('No pudimos cargar las plantillas'), findsOneWidget);
    expect(find.text('No hay conexión a internet'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);

    routines.shouldFail = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('start_template_t1')), findsOneWidget);
    expect(find.text('No pudimos cargar las plantillas'), findsNothing);
  });
}

class _TestApp {
  _TestApp({
    required this.routines,
    required this.sessions,
    HomeInsights? insights,
    FakeNotificationScheduler? notifications,
  }) : insights = insights ?? _insights(),
       notifications = notifications ?? FakeNotificationScheduler() {
    addTearDown(auth.dispose);
    router = GoRouter(
      initialLocation: '/workout/start',
      routes: [
        GoRoute(
          path: '/workout/start',
          builder: (_, _) => const StartWorkoutPage(),
        ),
        GoRoute(
          path: '/workout',
          builder: (_, _) => const Scaffold(body: Text('workout-screen')),
        ),
        GoRoute(
          path: '/templates/new',
          builder: (_, _) => const Scaffold(body: Text('template-new')),
        ),
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('home-screen')),
        ),
      ],
    );
    addTearDown(router.dispose);
  }

  final FakeRoutineRepository routines;
  final FakeActiveSessionRepository sessions;
  final HomeInsights insights;
  final FakeNotificationScheduler notifications;
  final FakeAuthRepository auth = FakeAuthRepository(initialUserId: 'user-1');
  late final GoRouter router;

  Widget build() {
    return ProviderScope(
      retry: (_, _) => null,
      overrides: [
        routineRepositoryProvider.overrideWithValue(routines),
        activeSessionRepositoryProvider.overrideWithValue(sessions),
        notificationSchedulerProvider.overrideWithValue(notifications),
        authRepositoryProvider.overrideWithValue(auth),
        homeInsightsControllerProvider.overrideWith(
          () => _FakeHomeInsightsController(insights),
        ),
      ],
      child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
    );
  }
}

class _FakeHomeInsightsController extends HomeInsightsController {
  _FakeHomeInsightsController(this.insights);

  final HomeInsights insights;

  @override
  Future<HomeInsights> build() async => insights;
}

class _FailingRoutineRepository extends FakeRoutineRepository {
  _FailingRoutineRepository({super.templates});

  bool shouldFail = true;

  @override
  Future<Result<List<RoutineTemplateSummary>>> fetchTemplates() async {
    if (shouldFail) {
      return const Failure(NetworkError());
    }
    return super.fetchTemplates();
  }
}

class _FailingActiveSessionRepository extends FakeActiveSessionRepository {
  @override
  Future<ActiveSession?> load() async {
    throw const UnexpectedError('No se pudo leer la sesión.');
  }
}

RoutineTemplate _template(String id, String title, {DateTime? updatedAt}) {
  return RoutineTemplate(
    id: id,
    title: title,
    updatedAt: updatedAt ?? DateTime(2026, 11, 28),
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

HomeInsights _insights({NextRoutine? nextRoutine}) {
  return HomeInsights(
    weekStart: DateTime(2026, 11, 23),
    weekEnd: DateTime(2026, 11, 29, 23, 59),
    weeklyGoal: 4,
    sessionsCount: 0,
    trainedDays: const [],
    nextRoutine: nextRoutine,
    recentSessions: const [],
    improvements: const [],
    prCount: 0,
    weeklySeries: const [],
    loadedAt: DateTime(2026, 11, 29, 10),
  );
}
