import 'package:cr_pro/features/workout/domain/exercise_best.dart';
import 'package:cr_pro/features/workout/domain/session_improvements.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SessionImprovementsCalculator', () {
    test('una sesión con 40×8 → 45×8 y 95×8 → 95×10 produce dos mejoras', () {
      final session = _session([
        _exercise('e1', 'Press banca', [_set(1, 45, 8)]),
        _exercise('e2', 'Sentadilla', [_set(1, 95, 10)]),
      ]);

      final improvements = SessionImprovementsCalculator.calculate(
        session: session,
        ghosts: {
          'e1': [const GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
          'e2': [const GhostSet(setNumber: 1, weightKg: 95, reps: 8)],
        },
      );

      expect(improvements, hasLength(2));

      final press = improvements.firstWhere(
        (improvement) => improvement.exerciseId == 'e1',
      );
      expect(press.exerciseName, 'Press banca');
      expect(press.setNumber, 1);
      expect(press.previousWeightKg, 40);
      expect(press.previousReps, 8);
      expect(press.weightKg, 45);
      expect(press.reps, 8);
      expect(press.deltaWeightKg, 5);
      expect(press.deltaReps, 0);
      expect(press.isPr, isFalse);

      final squat = improvements.firstWhere(
        (improvement) => improvement.exerciseId == 'e2',
      );
      expect(squat.exerciseName, 'Sentadilla');
      expect(squat.setNumber, 1);
      expect(squat.previousWeightKg, 95);
      expect(squat.previousReps, 8);
      expect(squat.weightKg, 95);
      expect(squat.reps, 10);
      expect(squat.deltaWeightKg, 0);
      expect(squat.deltaReps, 2);
      expect(squat.isPr, isFalse);
    });

    test('un set nuevo no produce comparación', () {
      final session = _session([
        _exercise('e1', 'Press banca', [_set(1, 40, 8), _set(2, 45, 8)]),
      ]);

      final improvements = SessionImprovementsCalculator.calculate(
        session: session,
        ghosts: {
          'e1': [const GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
        },
      );

      expect(improvements, isEmpty);
    });

    test('bajar el peso y subir reps no cuenta como mejora', () {
      final session = _session([
        _exercise('e1', 'Press banca', [_set(1, 40, 12)]),
      ]);

      final improvements = SessionImprovementsCalculator.calculate(
        session: session,
        ghosts: {
          'e1': [const GhostSet(setNumber: 1, weightKg: 45, reps: 8)],
        },
      );

      expect(improvements, isEmpty);
    });

    test('elige una sola mejora por ejercicio con el mayor delta de peso', () {
      final session = _session([
        _exercise('e1', 'Press banca', [_set(1, 45, 8), _set(2, 50, 8)]),
      ]);

      final improvements = SessionImprovementsCalculator.calculate(
        session: session,
        ghosts: {
          'e1': [
            const GhostSet(setNumber: 1, weightKg: 40, reps: 8),
            const GhostSet(setNumber: 2, weightKg: 40, reps: 8),
          ],
        },
      );

      expect(improvements, hasLength(1));
      expect(improvements.single.setNumber, 2);
      expect(improvements.single.deltaWeightKg, 10);
    });

    test('en empate de peso elige el mayor delta de reps', () {
      final session = _session([
        _exercise('e1', 'Press banca', [_set(1, 45, 8), _set(2, 45, 10)]),
      ]);

      final improvements = SessionImprovementsCalculator.calculate(
        session: session,
        ghosts: {
          'e1': [
            const GhostSet(setNumber: 1, weightKg: 40, reps: 8),
            const GhostSet(setNumber: 2, weightKg: 40, reps: 8),
          ],
        },
      );

      expect(improvements, hasLength(1));
      expect(improvements.single.setNumber, 2);
      expect(improvements.single.deltaWeightKg, 5);
      expect(improvements.single.deltaReps, 2);
    });

    test('en empate total elige la serie más baja', () {
      final session = _session([
        _exercise('e1', 'Press banca', [_set(1, 45, 10), _set(2, 45, 10)]),
      ]);

      final improvements = SessionImprovementsCalculator.calculate(
        session: session,
        ghosts: {
          'e1': [
            const GhostSet(setNumber: 1, weightKg: 40, reps: 8),
            const GhostSet(setNumber: 2, weightKg: 40, reps: 8),
          ],
        },
      );

      expect(improvements, hasLength(1));
      expect(improvements.single.setNumber, 1);
    });

    test('sin bests no marca récords', () {
      final session = _session([
        _exercise('e1', 'Press banca', [_set(1, 45, 8)]),
      ]);

      final improvements = SessionImprovementsCalculator.calculate(
        session: session,
        ghosts: {
          'e1': [const GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
        },
      );

      expect(improvements, hasLength(1));
      expect(improvements.single.isPr, isFalse);
    });

    test('marca récord de peso cuando supera el máximo histórico', () {
      final session = _session([
        _exercise('e1', 'Press banca', [_set(1, 45, 8)]),
      ]);

      final improvements = SessionImprovementsCalculator.calculate(
        session: session,
        ghosts: {
          'e1': [const GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
        },
        bests: {
          'e1': const ExerciseBest(
            exerciseId: 'e1',
            maxWeightKg: 40,
            repsAtMaxWeight: 8,
            maxReps: 12,
            weightAtMaxReps: 30,
          ),
        },
      );

      expect(improvements, hasLength(1));
      expect(improvements.single.isPr, isTrue);
    });

    test('marca récord de reps al mismo peso máximo', () {
      final session = _session([
        _exercise('e1', 'Press banca', [_set(1, 45, 10)]),
      ]);

      final improvements = SessionImprovementsCalculator.calculate(
        session: session,
        ghosts: {
          'e1': [const GhostSet(setNumber: 1, weightKg: 45, reps: 8)],
        },
        bests: {
          'e1': const ExerciseBest(
            exerciseId: 'e1',
            maxWeightKg: 45,
            repsAtMaxWeight: 8,
            maxReps: 8,
            weightAtMaxReps: 45,
          ),
        },
      );

      expect(improvements, hasLength(1));
      expect(improvements.single.isPr, isTrue);
    });

    test('no marca récord si no supera el máximo ni las reps históricas', () {
      final session = _session([
        _exercise('e1', 'Press banca', [_set(1, 40, 10)]),
      ]);

      final improvements = SessionImprovementsCalculator.calculate(
        session: session,
        ghosts: {
          'e1': [const GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
        },
        bests: {
          'e1': const ExerciseBest(
            exerciseId: 'e1',
            maxWeightKg: 45,
            repsAtMaxWeight: 8,
            maxReps: 15,
            weightAtMaxReps: 30,
          ),
        },
      );

      expect(improvements, hasLength(1));
      expect(improvements.single.isPr, isFalse);
    });

    test('no marca récord si el ejercicio no tiene bests', () {
      final session = _session([
        _exercise('e1', 'Press banca', [_set(1, 45, 8)]),
      ]);

      final improvements = SessionImprovementsCalculator.calculate(
        session: session,
        ghosts: {
          'e1': [const GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
        },
        bests: const {},
      );

      expect(improvements, hasLength(1));
      expect(improvements.single.isPr, isFalse);
    });

    test('solo devuelve mejoras: ninguna entrada atenuada o de regresión', () {
      final session = _session([
        _exercise('e1', 'Press banca', [
          _set(1, 45, 8),
          _set(2, 40, 12),
          _set(3, 40, 8),
        ]),
      ]);

      final improvements = SessionImprovementsCalculator.calculate(
        session: session,
        ghosts: {
          'e1': [
            const GhostSet(setNumber: 1, weightKg: 40, reps: 8),
            const GhostSet(setNumber: 2, weightKg: 45, reps: 8),
            const GhostSet(setNumber: 3, weightKg: 40, reps: 8),
          ],
        },
      );

      expect(improvements, hasLength(1));
      expect(improvements.single.setNumber, 1);
      for (final improvement in improvements) {
        expect(
          improvement.deltaWeightKg > 0 ||
              (improvement.deltaWeightKg == 0 && improvement.deltaReps > 0),
          isTrue,
        );
      }
    });

    test('ignora series incompletas aunque tengan dato fantasma', () {
      final session = _session([
        _exercise('e1', 'Press banca', [_set(1, 45, 8, completed: false)]),
      ]);

      final improvements = SessionImprovementsCalculator.calculate(
        session: session,
        ghosts: {
          'e1': [const GhostSet(setNumber: 1, weightKg: 40, reps: 8)],
        },
      );

      expect(improvements, isEmpty);
    });
  });
}

ActiveSession _session(List<ActiveExercise> exercises) {
  return ActiveSession(
    clientSessionId: 'session-1',
    title: 'Entrenamiento',
    startedAtMs: 1000,
    exercises: exercises,
  );
}

ActiveExercise _exercise(String exerciseId, String name, List<ActiveSet> sets) {
  return ActiveExercise(
    exerciseId: exerciseId,
    name: name,
    sortOrder: 1,
    sets: sets,
  );
}

ActiveSet _set(
  int setNumber,
  double weightKg,
  int reps, {
  bool completed = true,
}) {
  return ActiveSet(
    setNumber: setNumber,
    weightKg: weightKg,
    reps: reps,
    completed: completed,
    completedAtMs: completed ? 2000 : null,
  );
}
