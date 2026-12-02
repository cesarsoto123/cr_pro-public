import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/domain/user_profile.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/exercises/data/exercise_providers.dart';
import 'package:cr_pro/features/routines/data/routine_providers.dart';
import 'package:cr_pro/features/routines/domain/routine_exercise.dart';
import 'package:cr_pro/features/routines/domain/routine_target_set.dart';
import 'package:cr_pro/features/routines/domain/routine_template.dart';
import 'package:cr_pro/features/routines/presentation/routines_page.dart';
import 'package:cr_pro/features/workout/data/workout_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/fake_auth_repository.dart';
import '../exercises/fake_exercise_repository.dart';
import '../workout/fake_active_session_repository.dart';
import 'fake_routine_repository.dart';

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
  testWidgets('abre en Plantillas con las rutinas y el FAB correcto', (
    tester,
  ) async {
    await _pumpRoutines(tester);

    expect(find.byKey(const Key('routines_title')), findsOneWidget);
    expect(find.byKey(const Key('routines_segment_templates')), findsOneWidget);
    expect(find.byKey(const Key('routines_segment_catalog')), findsOneWidget);
    expect(find.byKey(const Key('template_t1')), findsOneWidget);
    expect(find.text('Empuje A'), findsOneWidget);
    expect(find.text('Press de banca · Press inclinado'), findsOneWidget);
    expect(find.byKey(const Key('template_add')), findsOneWidget);
    expect(find.byKey(const Key('catalog_add')), findsNothing);
    expect(find.byKey(const Key('app_nav_routines_active')), findsOneWidget);
  });

  testWidgets('cambia al catálogo y conserva la búsqueda al volver', (
    tester,
  ) async {
    await _pumpRoutines(tester);

    await tester.tap(find.byKey(const Key('routines_segment_catalog')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('catalog_search')), findsOneWidget);
    expect(find.byKey(const Key('exercise_e1')), findsOneWidget);
    expect(find.byKey(const Key('catalog_add')), findsOneWidget);
    expect(find.byKey(const Key('template_add')), findsNothing);

    await tester.enterText(
      find.byKey(const Key('catalog_search')),
      'sentadilla',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('exercise_e1')), findsNothing);
    expect(find.byKey(const Key('exercise_e2')), findsOneWidget);

    await tester.tap(find.byKey(const Key('routines_segment_templates')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('template_t1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('routines_segment_catalog')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('exercise_e2')), findsOneWidget);
    expect(find.byKey(const Key('exercise_e1')), findsNothing);
  });

  testWidgets('el FAB de plantillas abre el editor', (tester) async {
    final router = await _pumpRoutines(tester);

    await tester.tap(find.byKey(const Key('template_add')));
    await tester.pumpAndSettle();

    expect(find.text('template-editor-screen'), findsOneWidget);
    router.go('/templates');
    await tester.pumpAndSettle();
  });

  testWidgets('el FAB del catálogo abre el formulario de ejercicio', (
    tester,
  ) async {
    await _pumpRoutines(tester);

    await tester.tap(find.byKey(const Key('routines_segment_catalog')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('catalog_add')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('exercise_name')), findsOneWidget);
    expect(find.byKey(const Key('exercise_save')), findsOneWidget);
  });

  testWidgets('elimina una plantilla con confirmación', (tester) async {
    await _pumpRoutines(tester);

    await tester.tap(find.byKey(const Key('template_delete_t1')));
    await tester.pumpAndSettle();

    expect(find.text('Eliminar plantilla'), findsOneWidget);
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    expect(find.text('Aún no tienes plantillas'), findsOneWidget);
    expect(find.byKey(const Key('template_empty_create')), findsOneWidget);
  });

  testWidgets('sin plantillas ofrece crear la primera', (tester) async {
    final router = await _pumpRoutines(tester, templates: const []);

    expect(find.text('Aún no tienes plantillas'), findsOneWidget);

    await tester.tap(find.byKey(const Key('template_empty_create')));
    await tester.pumpAndSettle();

    expect(find.text('template-editor-screen'), findsOneWidget);
    router.go('/templates');
    await tester.pumpAndSettle();
  });
}

Future<GoRouter> _pumpRoutines(
  WidgetTester tester, {
  List<RoutineTemplate>? templates,
}) async {
  tester.view.physicalSize = const Size(440 * 3, 1400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final auth = FakeAuthRepository(
    profile: _profile,
    initialUserId: _profile.id,
  );
  addTearDown(auth.dispose);

  final routines = FakeRoutineRepository(
    templates:
        templates ??
        [
          RoutineTemplate(
            id: 't1',
            title: 'Empuje A',
            updatedAt: DateTime(2026, 11, 25),
            exercises: const [
              RoutineExercise(
                exerciseId: 'e1',
                exerciseName: 'Press de banca',
                sortOrder: 1,
                sets: [
                  RoutineTargetSet(
                    setNumber: 1,
                    targetReps: 10,
                    restSeconds: 90,
                  ),
                ],
              ),
              RoutineExercise(
                exerciseId: 'e3',
                exerciseName: 'Press inclinado',
                sortOrder: 2,
                sets: [
                  RoutineTargetSet(
                    setNumber: 1,
                    targetReps: 10,
                    restSeconds: 90,
                  ),
                ],
              ),
            ],
          ),
        ],
  );

  final router = GoRouter(
    initialLocation: '/templates',
    routes: [
      GoRoute(path: '/templates', builder: (_, _) => const RoutinesPage()),
      GoRoute(
        path: '/templates/new',
        builder: (_, _) => const Scaffold(body: Text('template-editor-screen')),
      ),
      GoRoute(
        path: '/templates/:id',
        builder: (_, _) => const Scaffold(body: Text('template-editor-screen')),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('home-screen')),
      ),
      GoRoute(
        path: '/progress',
        builder: (_, _) => const Scaffold(body: Text('progress-screen')),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, _) => const Scaffold(body: Text('profile-screen')),
      ),
      GoRoute(
        path: '/workout/start',
        builder: (_, _) => const Scaffold(body: Text('train-screen')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        routineRepositoryProvider.overrideWithValue(routines),
        exerciseRepositoryProvider.overrideWithValue(FakeExerciseRepository()),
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
