import 'dart:async';

import 'package:cr_pro/app/app.dart';
import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/domain/user_profile.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/exercises/data/exercise_providers.dart';
import 'package:cr_pro/features/home/data/home_providers.dart';
import 'package:cr_pro/features/routines/data/routine_providers.dart';
import 'package:cr_pro/features/routines/domain/routine_exercise.dart';
import 'package:cr_pro/features/workout/data/workout_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth_repository.dart';
import '../exercises/fake_exercise_repository.dart';
import '../home/fake_home_repository.dart';
import '../workout/fake_active_session_repository.dart';
import 'fake_routine_repository.dart';

const UserProfile _profile = UserProfile(
  id: 'user-1',
  email: 'cliente@example.com',
  displayName: 'Cliente Demo',
  role: UserRole.client,
  preferredUnit: WeightUnit.lb,
  isActive: true,
);

Future<({FakeRoutineRepository routines, FakeHomeRepository home})> _pumpApp(
  WidgetTester tester, {
  FakeRoutineRepository? routines,
}) async {
  final auth = FakeAuthRepository(
    profile: _profile,
    initialUserId: _profile.id,
  );
  final exercises = FakeExerciseRepository();
  final routinesRepository = routines ?? FakeRoutineRepository();
  final home = FakeHomeRepository(
    insights: buildTestHomeInsights(
      withSessions: false,
      withNextRoutine: false,
    ),
  );

  addTearDown(auth.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        exerciseRepositoryProvider.overrideWithValue(exercises),
        routineRepositoryProvider.overrideWithValue(routinesRepository),
        homeRepositoryProvider.overrideWithValue(home),
        activeSessionRepositoryProvider.overrideWithValue(
          FakeActiveSessionRepository(),
        ),
      ],
      child: const CrProApp(),
    ),
  );
  await tester.pumpAndSettle();
  return (routines: routinesRepository, home: home);
}

void main() {
  testWidgets('crea una plantilla con un ejercicio', (tester) async {
    final harness = await _pumpApp(tester);
    final routines = harness.routines;

    expect(find.textContaining('Hola, Cliente Demo'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('home_empty_create')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home_empty_create')));
    await tester.pumpAndSettle();

    expect(find.text('Nueva plantilla'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('template_title')),
      'Rutina de prueba',
    );

    await tester.tap(find.byKey(const Key('template_add_exercise')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('exercise_pick_e1')));
    await tester.pumpAndSettle();

    expect(find.text('Press de banca'), findsOneWidget);

    await tester.tap(find.byKey(const Key('template_save')));
    await tester.pumpAndSettle();

    expect(routines.templates, hasLength(1));
    expect(routines.templates.single.title, 'Rutina de prueba');
    expect(
      routines.templates.single.exercises.single.exerciseName,
      'Press de banca',
    );
    expect(harness.home.fetchCount, greaterThan(1));
  });

  testWidgets('un doble toque guarda una sola plantilla', (tester) async {
    final routines = _DelayedSaveRoutineRepository();
    await _pumpApp(tester, routines: routines);

    await tester.scrollUntilVisible(
      find.byKey(const Key('home_empty_create')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home_empty_create')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('template_title')),
      'Rutina única',
    );
    await tester.tap(find.byKey(const Key('template_add_exercise')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('exercise_pick_e1')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('template_save')));
    await tester.tap(find.byKey(const Key('template_save')));
    expect(routines.saveCalls, 1);

    routines.gate.complete();
    await tester.pumpAndSettle();

    expect(routines.templates, hasLength(1));
    expect(routines.templates.single.title, 'Rutina única');
  });
}

class _DelayedSaveRoutineRepository extends FakeRoutineRepository {
  final Completer<void> gate = Completer<void>();
  int saveCalls = 0;

  @override
  Future<Result<String>> saveTemplate({
    String? templateId,
    required String title,
    required List<RoutineExercise> exercises,
  }) async {
    saveCalls++;
    await gate.future;
    return super.saveTemplate(
      templateId: templateId,
      title: title,
      exercises: exercises,
    );
  }
}
