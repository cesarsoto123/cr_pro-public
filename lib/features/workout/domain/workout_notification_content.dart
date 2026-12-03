import 'workout_models.dart';
import 'workout_progress.dart';

enum WorkoutNotificationAction { completeSet, openApp, finishWorkout }

class WorkoutNotificationContent {
  const WorkoutNotificationContent({
    required this.title,
    required this.body,
    required this.action,
    this.nextSet,
  });

  final String title;
  final String body;
  final WorkoutNotificationAction action;
  final NextWorkoutSet? nextSet;

  String get actionLabel {
    return switch (action) {
      WorkoutNotificationAction.completeSet => 'Completar serie',
      WorkoutNotificationAction.openApp => 'Abrir app',
      WorkoutNotificationAction.finishWorkout => 'Abrir para finalizar',
    };
  }
}

WorkoutNotificationContent buildWorkoutNotificationContent(
  ActiveSession session,
) {
  final title = session.title;
  final next = nextWorkoutSet(session);

  if (session.exercises.isEmpty) {
    return WorkoutNotificationContent(
      title: title,
      body: 'Agrega un ejercicio para comenzar.',
      action: WorkoutNotificationAction.openApp,
    );
  }

  if (next == null) {
    return WorkoutNotificationContent(
      title: title,
      body: 'Todo listo. Abre la app para finalizar.',
      action: WorkoutNotificationAction.finishWorkout,
    );
  }

  if (!canCompleteFromNotification(next.set)) {
    return WorkoutNotificationContent(
      title: title,
      body: 'Completa las repeticiones de ${next.exercise.name} en la app.',
      action: WorkoutNotificationAction.openApp,
      nextSet: next,
    );
  }

  return WorkoutNotificationContent(
    title: title,
    body:
        'Siguiente: ${next.exercise.name} · serie ${next.set.setNumber} '
        'de ${next.exercise.sets.length}',
    action: WorkoutNotificationAction.completeSet,
    nextSet: next,
  );
}
