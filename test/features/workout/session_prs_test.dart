import 'package:cr_pro/features/workout/domain/exercise_best.dart';
import 'package:cr_pro/features/workout/domain/session_prs.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SessionPrsCalculator', () {
    test('sin mejores marcas no devuelve récords', () {
      final records = SessionPrsCalculator.calculate(
        session: _session([
          _exercise([_set(1, 50, 5)]),
        ]),
        bests: const {},
      );

      expect(records, isEmpty);
    });

    test('marca récord de peso al superar el máximo histórico', () {
      final records = SessionPrsCalculator.calculate(
        session: _session([
          _exercise([_set(1, 50, 5)]),
        ]),
        bests: {'e1': _best(maxWeightKg: 45, repsAtMaxWeight: 8)},
      );

      expect(records, hasLength(1));
      expect(records.single.exerciseId, 'e1');
      expect(records.single.exerciseName, 'Press de banca');
      expect(records.single.setNumber, 1);
      expect(records.single.weightKg, 50);
      expect(records.single.reps, 5);
      expect(records.single.kind, SessionPrKind.weight);
    });

    test('marca récord de reps al mismo peso máximo', () {
      final records = SessionPrsCalculator.calculate(
        session: _session([
          _exercise([_set(1, 45, 10)]),
        ]),
        bests: {'e1': _best(maxWeightKg: 45, repsAtMaxWeight: 8)},
      );

      expect(records, hasLength(1));
      expect(records.single.kind, SessionPrKind.reps);
      expect(records.single.reps, 10);
    });

    test('no marca récord si baja el peso aunque suban las reps', () {
      final records = SessionPrsCalculator.calculate(
        session: _session([
          _exercise([_set(1, 40, 20)]),
        ]),
        bests: {'e1': _best(maxWeightKg: 45, repsAtMaxWeight: 8)},
      );

      expect(records, isEmpty);
    });

    test('no marca récord si iguala el máximo sin superar las reps', () {
      final records = SessionPrsCalculator.calculate(
        session: _session([
          _exercise([_set(1, 45, 8)]),
        ]),
        bests: {'e1': _best(maxWeightKg: 45, repsAtMaxWeight: 8)},
      );

      expect(records, isEmpty);
    });

    test('un set nuevo puede ser récord', () {
      final records = SessionPrsCalculator.calculate(
        session: _session([
          _exercise([_set(2, 50, 5)]),
        ]),
        bests: {'e1': _best(maxWeightKg: 45, repsAtMaxWeight: 8)},
      );

      expect(records, hasLength(1));
      expect(records.single.setNumber, 2);
      expect(records.single.kind, SessionPrKind.weight);
    });

    test('ignora sets incompletos aunque superen la marca', () {
      final records = SessionPrsCalculator.calculate(
        session: _session([
          _exercise([_set(1, 50, 5, completed: false)]),
        ]),
        bests: {'e1': _best(maxWeightKg: 45, repsAtMaxWeight: 8)},
      );

      expect(records, isEmpty);
    });

    test('elige un récord por ejercicio con el mayor peso', () {
      final records = SessionPrsCalculator.calculate(
        session: _session([
          _exercise([_set(1, 50, 5), _set(2, 55, 3)]),
          _exercise([_set(1, 100, 1)], exerciseId: 'e2', name: 'Sentadilla'),
        ]),
        bests: {
          'e1': _best(maxWeightKg: 45, repsAtMaxWeight: 8),
          'e2': _best(exerciseId: 'e2', maxWeightKg: 95, repsAtMaxWeight: 2),
        },
      );

      expect(records, hasLength(2));
      final press = records.firstWhere((record) => record.exerciseId == 'e1');
      expect(press.setNumber, 2);
      expect(press.weightKg, 55);
      final squat = records.firstWhere((record) => record.exerciseId == 'e2');
      expect(squat.setNumber, 1);
      expect(squat.weightKg, 100);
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

ActiveExercise _exercise(
  List<ActiveSet> sets, {
  String exerciseId = 'e1',
  String name = 'Press de banca',
}) {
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

ExerciseBest _best({
  String exerciseId = 'e1',
  required double maxWeightKg,
  required int repsAtMaxWeight,
}) {
  return ExerciseBest(
    exerciseId: exerciseId,
    maxWeightKg: maxWeightKg,
    repsAtMaxWeight: repsAtMaxWeight,
    maxReps: repsAtMaxWeight,
    weightAtMaxReps: maxWeightKg,
  );
}
