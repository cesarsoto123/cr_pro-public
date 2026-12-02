import 'package:cr_pro/features/history/data/history_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final map = <String, dynamic>{
    'id': 'session-1',
    'session_title': 'Rutina',
    'start_time': '2026-11-06T18:00:00Z',
    'end_time': '2026-11-06T19:00:00Z',
    'duration_seconds': 3600,
    'workout_logs': [
      {
        'exercise_id': 'e1',
        'set_number': 1,
        'weight_kg': 60,
        'reps_completed': 10,
        'rir_actual': 2,
        'rest_seconds_taken': 90,
        'completed_at': '2026-11-06T18:10:00Z',
        'exercises': {'name': 'Press de banca'},
      },
      {
        'exercise_id': 'e1',
        'set_number': 2,
        'weight_kg': 70,
        'reps_completed': 8,
        'rir_actual': 1,
        'rest_seconds_taken': 120,
        'completed_at': '2026-11-06T18:20:00Z',
        'exercises': {'name': 'Press de banca'},
      },
    ],
  };

  test('summaryFromMap calcula tonelaje y series', () {
    final summary = HistoryMapper.summaryFromMap(map);

    expect(summary.id, 'session-1');
    expect(summary.setCount, 2);
    expect(summary.tonnageKg, 1160);
    expect(summary.durationSeconds, 3600);
  });

  test('summaryFromMap mapea routine_id y tolera su ausencia', () {
    final withRoutine = HistoryMapper.summaryFromMap({
      ...map,
      'routine_id': 'routine-1',
    });
    expect(withRoutine.routineId, 'routine-1');

    final withoutRoutine = HistoryMapper.summaryFromMap({...map});
    expect(withoutRoutine.routineId, isNull);
  });

  test('detailFromMap agrupa los logs con nombre de ejercicio', () {
    final detail = HistoryMapper.detailFromMap(map);

    expect(detail.logs, hasLength(2));
    expect(detail.logs.first.exerciseName, 'Press de banca');
    expect(detail.logs.first.weightKg, 60);
    expect(detail.logs.last.setNumber, 2);
  });

  test('progressFromMap calcula mejor peso y volumen', () {
    final point = HistoryMapper.progressFromMap(map);

    expect(point.sessionId, 'session-1');
    expect(point.maxWeightKg, 70);
    expect(point.volumeKg, 1160);
    expect(point.bestWeightReps, 8);
    expect(point.bestReps, 10);
    expect(point.bestRepsWeightKg, 60);
    expect(point.sessionTitle, 'Rutina');
    expect(point.durationSeconds, 3600);
    expect(point.date.isUtc, isFalse);
    expect(point.date, DateTime.parse(map['start_time'] as String).toLocal());
  });
}
