import 'package:cr_pro/features/coach/domain/coach_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CoachClient.fromMap mapea último entrenamiento y sesiones', () {
    final client = CoachClient.fromMap({
      'client_id': 'client-1',
      'display_name': 'Cliente Demo',
      'email': 'cliente@example.com',
      'last_workout_at': '2026-11-06T18:00:00Z',
      'session_count': 3,
    });

    expect(client.clientId, 'client-1');
    expect(client.displayName, 'Cliente Demo');
    expect(client.lastWorkoutAt, isNotNull);
    expect(client.sessionCount, 3);
  });

  test('CoachClient.fromMap tolera último entrenamiento nulo', () {
    final client = CoachClient.fromMap({
      'client_id': 'client-2',
      'display_name': 'Sin sesiones',
      'email': 'sin@example.com',
      'last_workout_at': null,
      'session_count': 0,
    });

    expect(client.lastWorkoutAt, isNull);
    expect(client.sessionCount, 0);
  });
}
