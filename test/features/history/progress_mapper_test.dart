import 'package:cr_pro/features/history/data/progress_mapper.dart';
import 'package:cr_pro/features/history/domain/progress_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('trainedFromSessions usa la última y la anterior sesión', () {
    final rows = <Map<String, dynamic>>[
      {
        'start_time': '2026-11-29T10:00:00Z',
        'workout_logs': [
          {
            'exercise_id': 'e1',
            'weight_kg': 45,
            'reps_completed': 8,
            'exercises': {'name': 'Press banca', 'muscle_group': 'Pecho'},
          },
          {
            'exercise_id': 'e1',
            'weight_kg': 40,
            'reps_completed': 10,
            'exercises': {'name': 'Press banca', 'muscle_group': 'Pecho'},
          },
        ],
      },
      {
        'start_time': '2026-11-22T10:00:00Z',
        'workout_logs': [
          {
            'exercise_id': 'e1',
            'weight_kg': 40,
            'reps_completed': 8,
            'exercises': {'name': 'Press banca', 'muscle_group': 'Pecho'},
          },
        ],
      },
      {'start_time': '2026-11-20T10:00:00Z', 'workout_logs': <dynamic>[]},
    ];

    final list = ProgressMapper.trainedFromSessions(rows);

    expect(list, hasLength(1));
    final item = list.single;
    expect(item.exerciseId, 'e1');
    expect(item.name, 'Press banca');
    expect(item.muscleGroup, 'Pecho');
    expect(item.bestWeightKg, 45);
    expect(item.bestWeightReps, 8);
    expect(item.bestReps, 10);
    expect(item.bestRepsWeightKg, 40);
    expect(item.deltaWeightKg, 5);
    expect(item.deltaReps, 2);
    expect(item.lastTrainedAt.isUtc, isFalse);
  });

  test('trainedFromSessions tolera una sola sesión y logs vacíos', () {
    final rows = <Map<String, dynamic>>[
      {
        'start_time': '2026-11-29T10:00:00Z',
        'workout_logs': [
          {
            'exercise_id': 'e1',
            'weight_kg': 0,
            'reps_completed': 12,
            'exercises': {'name': 'Dominadas', 'muscle_group': 'Espalda'},
          },
        ],
      },
    ];

    final item = ProgressMapper.trainedFromSessions(rows).single;
    expect(item.bestWeightKg, 0);
    expect(item.bestReps, 12);
    expect(item.deltaWeightKg, isNull);
    expect(item.deltaReps, isNull);
  });

  test('comparisonFromRpc indexa por ejercicio y serie', () {
    final previous = ProgressMapper.comparisonFromRpc([
      {
        'exercise_id': 'e1',
        'set_number': 1,
        'previous_weight_kg': 40,
        'previous_reps': 8,
        'previous_rir': 2,
        'previous_completed_at': '2026-11-22T10:00:00Z',
      },
      {
        'exercise_id': 'e1',
        'set_number': 2,
        'previous_weight_kg': null,
        'previous_reps': null,
      },
    ]);

    expect(previous, hasLength(1));
    final values = previous[SessionComparison.keyFor('e1', 1)];
    expect(values, isNotNull);
    expect(values!.previousWeightKg, 40);
    expect(values.previousReps, 8);
    expect(values.previousRir, 2);
    expect(values.previousDate, isNotNull);
    expect(previous[SessionComparison.keyFor('e1', 2)], isNull);
  });
}
