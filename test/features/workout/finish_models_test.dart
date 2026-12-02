import 'package:cr_pro/features/routines/domain/routine_exercise.dart';
import 'package:cr_pro/features/routines/domain/routine_target_set.dart';
import 'package:cr_pro/features/routines/domain/routine_template.dart';
import 'package:cr_pro/features/workout/domain/finish_models.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const completedSet = ActiveSet(
    setNumber: 1,
    weightKg: 60,
    reps: 10,
    rir: 2,
    completed: true,
    completedAtMs: 2000,
  );
  const pendingSet = ActiveSet(
    setNumber: 2,
    weightKg: 65,
    reps: 8,
    restSeconds: 120,
  );
  const session = ActiveSession(
    clientSessionId: 'session-1',
    title: 'Rutina',
    routineId: 'template-1',
    startedAtMs: 1000,
    exercises: [
      ActiveExercise(
        exerciseId: 'e1',
        name: 'Press',
        sortOrder: 1,
        sets: [completedSet, pendingSet],
      ),
    ],
  );

  FinishRequest requestFor(FinishChoice choice, {String? templateTitle}) {
    return FinishRequest(
      session: session,
      choice: choice,
      templateTitle: templateTitle,
    );
  }

  test('isEmpty detecta sesiones sin series completadas', () {
    expect(WorkoutChangeDetector.isEmpty(session), isFalse);
    const empty = ActiveSession(
      clientSessionId: 'session-2',
      title: 'Vacía',
      startedAtMs: 1000,
      exercises: [
        ActiveExercise(
          exerciseId: 'e1',
          name: 'Press',
          sortOrder: 1,
          sets: [pendingSet],
        ),
      ],
    );
    expect(WorkoutChangeDetector.isEmpty(empty), isTrue);
  });

  test('detecta series completadas sin peso', () {
    const zeroWeight = ActiveSession(
      clientSessionId: 'session-zero',
      title: 'Peso corporal',
      startedAtMs: 1000,
      exercises: [
        ActiveExercise(
          exerciseId: 'e1',
          name: 'Fondos',
          sortOrder: 1,
          sets: [
            ActiveSet(
              setNumber: 1,
              weightKg: 0,
              reps: 10,
              completed: true,
              completedAtMs: 2000,
            ),
            ActiveSet(
              setNumber: 2,
              weightKg: null,
              reps: 8,
              completed: true,
              completedAtMs: 3000,
            ),
          ],
        ),
        ActiveExercise(
          exerciseId: 'e2',
          name: 'Press',
          sortOrder: 2,
          sets: [
            ActiveSet(
              setNumber: 1,
              weightKg: 60,
              reps: 8,
              completed: true,
              completedAtMs: 4000,
            ),
            ActiveSet(setNumber: 2, weightKg: 0, reps: 10),
          ],
        ),
      ],
    );

    expect(WorkoutChangeDetector.zeroWeightCompletedSets(zeroWeight), 2);
    expect(WorkoutChangeDetector.zeroWeightCompletedSets(session), 0);
  });

  test('hasStructuralChanges compara ejercicios y series', () {
    final template = RoutineTemplate(
      id: 'template-1',
      title: 'Rutina',
      updatedAt: DateTime(2026),
      exercises: const [
        RoutineExercise(
          exerciseId: 'e1',
          exerciseName: 'Press',
          sortOrder: 1,
          sets: [
            RoutineTargetSet(
              setNumber: 1,
              targetWeightKg: 60,
              targetReps: 10,
              restSeconds: 90,
            ),
            RoutineTargetSet(
              setNumber: 2,
              targetWeightKg: 65,
              targetReps: 8,
              restSeconds: 120,
            ),
          ],
        ),
      ],
    );

    expect(
      WorkoutChangeDetector.hasStructuralChanges(session, template),
      isFalse,
    );

    final changed = RoutineTemplate(
      id: template.id,
      title: template.title,
      updatedAt: template.updatedAt,
      exercises: [
        template.exercises.single.copyWith(
          sets: [
            ...template.exercises.single.sets,
            template.exercises.single.sets.first,
          ],
        ),
      ],
    );
    expect(
      WorkoutChangeDetector.hasStructuralChanges(session, changed),
      isTrue,
    );
  });

  test('FinishRequest genera logs solo de series completadas', () {
    final request = requestFor(FinishChoice.saveValues);

    expect(request.logs, hasLength(1));
    expect(request.logs.single['exercise_id'], 'e1');
    expect(request.logs.single['weight_kg'], 60);
    expect(request.logs.single['reps_completed'], 10);
    expect(request.logs.single['completed_at'], isNotNull);
    expect(request.structure.single['exercise_id'], 'e1');
    expect((request.structure.single['sets'] as List).length, 2);
    expect(request.saveValues, isTrue);
    expect(request.updateTemplateFull, isFalse);
    expect(request.updateTemplateValues, isFalse);
    expect(request.saveAsTemplate, isFalse);
    expect(request.templateMode, 'none');
  });

  test('detachTemplate elimina el routine_id del cierre', () {
    expect(requestFor(FinishChoice.saveValues).routineId, 'template-1');
    final detached = FinishRequest(
      session: session,
      choice: FinishChoice.saveValues,
      detachTemplate: true,
    );
    expect(detached.routineId, isNull);
    expect(detached.templateMode, 'none');
  });

  test('cada choice mapea su templateMode', () {
    expect(requestFor(FinishChoice.updateTemplateFull).templateMode, 'full');
    expect(
      requestFor(FinishChoice.updateTemplateValues).templateMode,
      'values',
    );
    expect(requestFor(FinishChoice.saveAsTemplate).templateMode, 'new');
    expect(requestFor(FinishChoice.saveValues).templateMode, 'none');

    final saveAs = requestFor(
      FinishChoice.saveAsTemplate,
      templateTitle: 'Nueva',
    );
    expect(saveAs.saveAsTemplate, isTrue);
    expect(saveAs.updateTemplateFull, isFalse);
    expect(saveAs.templateTitle, 'Nueva');
  });

  test('los cuatro choices son distintos y tienen un solo modo activo', () {
    expect(FinishChoice.values.toSet(), hasLength(4));
    expect(
      FinishChoice.values
          .map((choice) => requestFor(choice).templateMode)
          .toSet(),
      {'none', 'full', 'values', 'new'},
    );

    for (final choice in FinishChoice.values) {
      final request = requestFor(choice);
      final activeGetters = [
        request.saveValues,
        request.updateTemplateFull,
        request.updateTemplateValues,
        request.saveAsTemplate,
      ].where((value) => value);

      expect(activeGetters, hasLength(1), reason: '$choice');
    }
  });
}
