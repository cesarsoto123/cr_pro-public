import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/domain/user_profile.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/history/data/history_providers.dart';
import 'package:cr_pro/features/history/domain/history_models.dart';
import 'package:cr_pro/features/history/domain/progress_models.dart';
import 'package:cr_pro/features/history/presentation/progress_page.dart';
import 'package:cr_pro/features/workout/data/workout_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/fake_auth_repository.dart';
import '../workout/fake_active_session_repository.dart';
import 'fake_history_repository.dart';

const UserProfile _profile = UserProfile(
  id: 'user-1',
  email: 'cesar@example.com',
  displayName: 'César',
  role: UserRole.client,
  preferredUnit: WeightUnit.lb,
  isActive: true,
  weeklyGoal: 4,
);

void main() {
  testWidgets('muestra ejercicios, mejores marcas y deltas', (tester) async {
    await _pumpProgress(tester);

    expect(find.byKey(const Key('progress_title')), findsOneWidget);
    expect(find.text('Ejercicios'), findsOneWidget);
    expect(find.text('Sesiones'), findsOneWidget);
    expect(find.text('Press banca'), findsOneWidget);
    expect(find.text('Sentadilla'), findsOneWidget);
    expect(find.text('+5 lb'), findsOneWidget);
    expect(find.text('+2 reps'), findsOneWidget);
    expect(find.byKey(const Key('progress_spark_e1')), findsOneWidget);
    expect(find.byKey(const Key('progress_spark_e2')), findsNothing);
    expect(find.byKey(const Key('app_nav_progress_active')), findsOneWidget);
  });

  testWidgets('busca por nombre y grupo', (tester) async {
    await _pumpProgress(tester);

    await tester.enterText(
      find.byKey(const Key('progress_search')),
      'sentadilla',
    );
    await tester.pumpAndSettle();

    expect(find.text('Press banca'), findsNothing);
    expect(find.text('Sentadilla'), findsOneWidget);
  });

  testWidgets('sin coincidencias ofrece limpiar la búsqueda', (tester) async {
    await _pumpProgress(tester);

    await tester.enterText(
      find.byKey(const Key('progress_search')),
      'ejercicio inexistente',
    );
    await tester.pumpAndSettle();

    expect(find.text('Sin resultados'), findsOneWidget);
    await tester.tap(find.byKey(const Key('progress_clear_search')));
    await tester.pumpAndSettle();

    expect(find.text('Press banca'), findsOneWidget);
    expect(find.text('Sin resultados'), findsNothing);
  });

  testWidgets('abre el detalle del ejercicio', (tester) async {
    await _pumpProgress(tester);

    await tester.tap(find.byKey(const Key('progress_exercise_e1')));
    await tester.pumpAndSettle();

    expect(find.text('progress-exercise-screen'), findsOneWidget);
  });

  testWidgets('la pestaña Sesiones muestra el historial', (tester) async {
    await _pumpProgress(tester);

    await tester.tap(find.byKey(const Key('progress_segment_sessions')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('history_s1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('history_s1')));
    await tester.pumpAndSettle();
    expect(find.text('history-detail-screen'), findsOneWidget);
  });

  testWidgets('la nav del shell abre sus destinos', (tester) async {
    final router = await _pumpProgress(tester);

    await tester.tap(find.byKey(const Key('app_nav_routines')));
    await tester.pumpAndSettle();
    expect(find.text('routines-screen'), findsOneWidget);
    router.go('/progress');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('app_nav_profile')));
    await tester.pumpAndSettle();
    expect(find.text('profile-screen'), findsOneWidget);
    router.go('/progress');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('app_nav_train')));
    await tester.pumpAndSettle();
    expect(find.text('train-module-screen'), findsOneWidget);
  });
}

Future<GoRouter> _pumpProgress(WidgetTester tester) async {
  tester.view.physicalSize = const Size(440 * 3, 1400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final auth = FakeAuthRepository(
    profile: _profile,
    initialUserId: _profile.id,
  );
  addTearDown(auth.dispose);

  final history = FakeHistoryRepository(
    trainedExercises: [
      TrainedExerciseSummary(
        exerciseId: 'e1',
        name: 'Press banca',
        muscleGroup: 'Pecho',
        lastTrainedAt: DateTime(2026, 11, 25),
        bestWeightKg: 20.411,
        bestWeightReps: 8,
        bestReps: 10,
        bestRepsWeightKg: 18.144,
        deltaWeightKg: 2.268,
        deltaReps: 2,
      ),
      TrainedExerciseSummary(
        exerciseId: 'e2',
        name: 'Sentadilla',
        muscleGroup: 'Cuádriceps',
        lastTrainedAt: DateTime(2026, 11, 24),
        bestWeightKg: 40,
        bestWeightReps: 6,
        bestReps: 10,
        bestRepsWeightKg: 35,
      ),
    ],
    sessions: [
      WorkoutSessionSummary(
        id: 's1',
        title: 'Empuje',
        startTime: DateTime(2026, 11, 25, 18),
        durationSeconds: 3000,
        tonnageKg: 1000,
        setCount: 9,
      ),
    ],
  );

  final router = GoRouter(
    initialLocation: '/progress',
    routes: [
      GoRoute(path: '/progress', builder: (_, _) => const ProgressPage()),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('home-screen')),
      ),
      GoRoute(
        path: '/templates',
        builder: (_, _) => const Scaffold(body: Text('routines-screen')),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, _) => const Scaffold(body: Text('profile-screen')),
      ),
      GoRoute(
        path: '/progress/exercises/:id',
        builder: (_, _) =>
            const Scaffold(body: Text('progress-exercise-screen')),
      ),
      GoRoute(
        path: '/history/:id',
        builder: (_, _) => const Scaffold(body: Text('history-detail-screen')),
      ),
      GoRoute(
        path: '/workout/start',
        builder: (_, _) => const Scaffold(body: Text('train-module-screen')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        historyRepositoryProvider.overrideWithValue(history),
        activeSessionRepositoryProvider.overrideWithValue(
          FakeActiveSessionRepository(),
        ),
      ],
      child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}
