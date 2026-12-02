import 'package:cr_pro/features/routines/data/routine_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('summaryFromMap ordena y extrae los nombres de ejercicios', () {
    final summary = RoutineMapper.summaryFromMap({
      'id': 'template-1',
      'title': 'Rutina Fuerza Empuje',
      'updated_at': '2026-11-20T10:00:00Z',
      'routine_exercises': [
        {
          'sort_order': 2,
          'exercises': {'name': 'Press militar'},
        },
        {
          'sort_order': 1,
          'exercises': {'name': 'Press de banca'},
        },
      ],
    });

    expect(summary.id, 'template-1');
    expect(summary.title, 'Rutina Fuerza Empuje');
    expect(summary.exerciseCount, 2);
    expect(summary.exerciseNames, ['Press de banca', 'Press militar']);
    expect(summary.updatedAt.isUtc, isFalse);
    expect(summary.updatedAt, DateTime.parse('2026-11-20T10:00:00Z').toLocal());
  });
}
