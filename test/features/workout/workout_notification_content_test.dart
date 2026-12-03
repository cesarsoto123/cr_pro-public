import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/domain/workout_notification_content.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('tarjeta con siguiente serie completable', () {
    final content = buildWorkoutNotificationContent(
      _session([
        const ActiveSet(setNumber: 1, completed: true, reps: 10),
        const ActiveSet(setNumber: 2, reps: 10),
      ]),
    );

    expect(content.title, 'Pull PPL');
    expect(content.body, 'Siguiente: Remo · serie 2 de 2');
    expect(content.action, WorkoutNotificationAction.completeSet);
    expect(content.actionLabel, 'Completar serie');
  });

  test('tarjeta cuando faltan repeticiones', () {
    final content = buildWorkoutNotificationContent(
      _session([const ActiveSet(setNumber: 1)]),
    );

    expect(content.body, 'Completa las repeticiones de Remo en la app.');
    expect(content.action, WorkoutNotificationAction.openApp);
    expect(content.actionLabel, 'Abrir app');
  });

  test('tarjeta cuando todo está completo', () {
    final content = buildWorkoutNotificationContent(
      _session([const ActiveSet(setNumber: 1, completed: true, reps: 10)]),
    );

    expect(content.body, 'Todo listo. Abre la app para finalizar.');
    expect(content.action, WorkoutNotificationAction.finishWorkout);
    expect(content.actionLabel, 'Abrir para finalizar');
  });

  test('tarjeta sin ejercicios', () {
    final content = buildWorkoutNotificationContent(
      const ActiveSession(
        clientSessionId: 's1',
        title: 'Entrenamiento libre',
        startedAtMs: 0,
        exercises: <ActiveExercise>[],
      ),
    );

    expect(content.body, 'Agrega un ejercicio para comenzar.');
    expect(content.action, WorkoutNotificationAction.openApp);
  });
}

ActiveSession _session(List<ActiveSet> sets) {
  return ActiveSession(
    clientSessionId: 's1',
    title: 'Pull PPL',
    startedAtMs: 0,
    exercises: [
      ActiveExercise(exerciseId: 'e1', name: 'Remo', sortOrder: 1, sets: sets),
    ],
  );
}
