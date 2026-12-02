import 'package:cr_pro/features/routines/domain/routine_exercise.dart';
import 'package:cr_pro/features/routines/domain/routine_target_set.dart';
import 'package:cr_pro/features/routines/domain/routine_validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const validSet = RoutineTargetSet(
    setNumber: 1,
    targetWeightKg: 60,
    targetReps: 10,
    targetRir: 2,
    restSeconds: 90,
  );

  const validExercise = RoutineExercise(
    exerciseId: 'e1',
    exerciseName: 'Press de banca',
    sortOrder: 1,
    sets: [validSet],
  );

  test('RoutineDraft válido no devuelve error', () {
    const draft = RoutineDraft(
      title: 'Rutina de fuerza',
      exercises: [validExercise],
    );

    expect(draft.validate(), isNull);
  });

  test('RoutineDraft rechaza título vacío', () {
    const draft = RoutineDraft(title: '  ', exercises: [validExercise]);
    expect(draft.validate(), isNotNull);
  });

  test('RoutineDraft rechaza plantilla sin ejercicios', () {
    const draft = RoutineDraft(title: 'Rutina', exercises: []);
    expect(draft.validate(), isNotNull);
  });

  test('RoutineDraft rechaza ejercicio sin series', () {
    const exercise = RoutineExercise(
      exerciseId: 'e1',
      exerciseName: 'Press',
      sortOrder: 1,
      sets: [],
    );
    const draft = RoutineDraft(title: 'Rutina', exercises: [exercise]);

    expect(draft.validate(), isNotNull);
  });

  test('RoutineDraft rechaza ejercicios duplicados', () {
    const draft = RoutineDraft(
      title: 'Rutina',
      exercises: [validExercise, validExercise],
    );

    expect(draft.validate(), isNotNull);
  });

  test('RoutineDraft rechaza series inválidas', () {
    const invalidSet = RoutineTargetSet(
      setNumber: 1,
      targetWeightKg: -1,
      targetReps: 0,
      targetRir: 6,
      restSeconds: 0,
    );
    const exercise = RoutineExercise(
      exerciseId: 'e1',
      exerciseName: 'Press',
      sortOrder: 1,
      sets: [invalidSet],
    );
    const draft = RoutineDraft(title: 'Rutina', exercises: [exercise]);

    expect(draft.validate(), isNotNull);
  });

  test('toRpcPayload genera la estructura esperada', () {
    const draft = RoutineDraft(title: 'Rutina', exercises: [validExercise]);

    final payload = draft.toRpcPayload();

    expect(payload, hasLength(1));
    expect(payload.first['exercise_id'], 'e1');
    final sets = payload.first['sets'] as List<Map<String, dynamic>>;
    expect(sets, hasLength(1));
    expect(sets.first['target_weight_kg'], 60);
    expect(sets.first['target_reps'], 10);
    expect(sets.first['target_rir'], 2);
    expect(sets.first['rest_seconds'], 90);
  });

  test('copyWith permite limpiar peso y RIR', () {
    final withWeight = validSet.copyWith(targetWeightKg: 60);
    final cleared = withWeight.copyWith(targetWeightKg: null, targetRir: null);

    expect(cleared.targetWeightKg, isNull);
    expect(cleared.targetRir, isNull);
  });

  test('RoutineExercise.copyWith actualiza orden y series', () {
    final updated = validExercise.copyWith(
      sortOrder: 2,
      sets: [validSet.copyWith(setNumber: 2)],
    );

    expect(updated.sortOrder, 2);
    expect(updated.sets.single.setNumber, 2);
  });
}
