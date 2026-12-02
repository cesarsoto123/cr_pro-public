import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/domain/workout_timer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('calcula tiempo transcurrido', () {
    expect(elapsedSecondsAt(1000, 61000), 60);
    expect(elapsedSecondsAt(1000, 500), 0);
  });

  test('calcula descanso restante', () {
    expect(remainingSecondsAt(61000, 31000), 30);
    expect(remainingSecondsAt(61000, 61000), 0);
    expect(remainingSecondsAt(null, 1000), 0);
  });

  test('formatea el reloj', () {
    expect(formatClock(0), '00:00');
    expect(formatClock(65), '01:05');
  });

  test('formatea el tiempo transcurrido con horas', () {
    expect(formatElapsedClock(0), '00:00:00');
    expect(formatElapsedClock(65), '00:01:05');
    expect(formatElapsedClock(3665), '01:01:05');
    expect(formatElapsedClock(90061), '25:01:01');
    expect(formatElapsedClock(-5), '00:00:00');
  });

  test('ActiveSession conserva datos en ida y vuelta', () {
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
          sets: [
            ActiveSet(
              setNumber: 1,
              weightKg: 60,
              reps: 10,
              rir: 2,
              completed: true,
              completedAtMs: 2000,
              restEndsAtMs: 92000,
            ),
          ],
        ),
      ],
    );

    final restored = ActiveSession.fromMap(session.toMap());

    expect(restored.clientSessionId, 'session-1');
    expect(restored.routineId, 'template-1');
    expect(restored.exercises.single.sets.single.weightKg, 60);
    expect(restored.exercises.single.sets.single.completed, isTrue);
    expect(restored.elapsedSecondsAt(61000), 60);
  });

  test('ActiveSet.copyWith permite limpiar valores', () {
    const set = ActiveSet(
      setNumber: 1,
      weightKg: 60,
      reps: 10,
      rir: 2,
      completed: true,
      completedAtMs: 1000,
      restEndsAtMs: 2000,
    );

    final cleared = set.copyWith(
      weightKg: null,
      reps: null,
      rir: null,
      completed: false,
      completedAtMs: null,
      restEndsAtMs: null,
    );

    expect(cleared.weightKg, isNull);
    expect(cleared.reps, isNull);
    expect(cleared.rir, isNull);
    expect(cleared.completed, isFalse);
    expect(cleared.completedAtMs, isNull);
    expect(cleared.restEndsAtMs, isNull);
  });
}
