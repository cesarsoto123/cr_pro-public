import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/domain/workout_progress.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('elige la primera serie pendiente en orden', () {
    final session = _session([
      _exercise('e1', [_set(1, completed: true, reps: 10), _set(2, reps: 10)]),
      _exercise('e2', [_set(1, reps: 8)]),
    ]);

    final next = nextWorkoutSet(session);

    expect(next!.exercise.exerciseId, 'e1');
    expect(next.set.setNumber, 2);
  });

  test('sin ejercicios o todo completo no hay siguiente serie', () {
    expect(nextWorkoutSet(_session([])), isNull);
    expect(
      nextWorkoutSet(
        _session([
          _exercise('e1', [_set(1, completed: true, reps: 10)]),
        ]),
      ),
      isNull,
    );
  });

  test('sin reps no se puede completar desde la notificación', () {
    expect(canCompleteFromNotification(_set(1)), isFalse);
    expect(canCompleteFromNotification(_set(1, reps: 0)), isFalse);
    expect(canCompleteFromNotification(_set(1, reps: 5)), isTrue);
  });

  test('completar limpia descansos previos y arranca uno nuevo', () {
    final session = _session([
      _exercise('e1', [
        _set(
          1,
          completed: true,
          reps: 10,
          completedAtMs: 0,
          restEndsAtMs: 90000,
        ),
        _set(2, reps: 10),
      ]),
      _exercise('e2', [_set(1, reps: 8, restEndsAtMs: 80000)]),
    ]);

    final result = completeWorkoutSet(
      session: session,
      exerciseId: 'e1',
      setNumber: 2,
      nowMs: 1000,
    );

    expect(result, isNotNull);
    expect(result!.restEndsAtMs, 91000);
    expect(result.session.updatedAtMs, 1000);
    expect(result.session.exercises[0].sets[0].restEndsAtMs, isNull);
    expect(result.session.exercises[1].sets[0].restEndsAtMs, isNull);
    expect(result.session.exercises[0].sets[1].completed, isTrue);
    expect(result.previousRests, hasLength(2));
  });

  test('la siguiente serie hereda valores solo si está vacía', () {
    final session = _session([
      _exercise('e1', [_set(1, reps: 10, weightKg: 50, rir: 2), _set(2)]),
    ]);

    final result = completeWorkoutSet(
      session: session,
      exerciseId: 'e1',
      setNumber: 1,
      nowMs: 1000,
    )!;

    final next = result.session.exercises.first.sets[1];
    expect(next.weightKg, 50);
    expect(next.reps, 10);
    expect(next.rir, 2);
  });

  test('una serie inexistente no modifica la sesión', () {
    final session = _session([
      _exercise('e1', [_set(1, reps: 10)]),
    ]);

    expect(
      completeWorkoutSet(
        session: session,
        exerciseId: 'e1',
        setNumber: 9,
        nowMs: 1000,
      ),
      isNull,
    );
  });

  test('el descanso activo es el más reciente que sigue vigente', () {
    final session = _session([
      _exercise('e1', [
        _set(1, completedAtMs: 10, restEndsAtMs: 2000),
        _set(2, completedAtMs: 20, restEndsAtMs: 3000),
        _set(3, completedAtMs: 30, restEndsAtMs: 500),
      ]),
    ]);

    final rest = activeRestAt(session, 1000);

    expect(rest!.set.setNumber, 2);
    expect(activeRestAt(session, 4000), isNull);
  });
}

ActiveSession _session(List<ActiveExercise> exercises) {
  return ActiveSession(
    clientSessionId: 's1',
    title: 'Pull PPL',
    startedAtMs: 0,
    exercises: exercises,
  );
}

ActiveExercise _exercise(String id, List<ActiveSet> sets) {
  return ActiveExercise(
    exerciseId: id,
    name: 'Ejercicio $id',
    sortOrder: int.parse(id.substring(1)),
    sets: sets,
  );
}

ActiveSet _set(
  int number, {
  bool completed = false,
  int? reps,
  double? weightKg,
  int? rir,
  int restSeconds = 90,
  int? completedAtMs,
  int? restEndsAtMs,
}) {
  return ActiveSet(
    setNumber: number,
    completed: completed,
    reps: reps,
    weightKg: weightKg,
    rir: rir,
    restSeconds: restSeconds,
    completedAtMs: completedAtMs,
    restEndsAtMs: restEndsAtMs,
  );
}
