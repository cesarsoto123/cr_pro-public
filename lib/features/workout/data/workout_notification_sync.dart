import '../../../core/services/notification_service.dart';
import '../domain/workout_models.dart';
import '../domain/workout_notification_content.dart';
import '../domain/workout_progress.dart';

/// Publishes the ongoing workout card and the rest countdown.
///
/// The rest cues (3-2-1 and end-of-rest bell) are scheduled separately by the
/// caller, together with the rest timer, so they fire with the app open or in
/// the background.
Future<void> syncWorkoutNotifications({
  required ActiveSession? session,
  required NotificationScheduler scheduler,
  required String hiveDir,
  required int nowMs,
  RestRef? previousRest,
}) async {
  if (session == null) {
    await scheduler.cancelWorkoutOngoing();
    return;
  }

  final content = buildWorkoutNotificationContent(session);
  final completeAction =
      content.action == WorkoutNotificationAction.completeSet;

  await scheduler.showWorkoutOngoing(
    title: content.title,
    body: content.body,
    startedAtMs: session.startedAtMs,
    actionId: completeAction ? 'complete_next_set' : 'open_workout',
    actionLabel: content.actionLabel,
    payload: 'complete_next_set|${session.clientSessionId}|$hiveDir',
    actionOpensApp: !completeAction,
  );

  final rest = activeRestAt(session, nowMs);
  if (rest != null) {
    await scheduler.showRestCountdown(
      sessionId: session.clientSessionId,
      exerciseId: rest.exercise.exerciseId,
      setNumber: rest.set.setNumber,
      title: 'Descanso',
      body: '${rest.exercise.name} · serie ${rest.set.setNumber}',
      endsAtMs: rest.set.restEndsAtMs!,
      payload: 'rest_timer',
    );
  } else if (previousRest != null) {
    await scheduler.cancelRestCountdown(
      sessionId: session.clientSessionId,
      exerciseId: previousRest.exerciseId,
      setNumber: previousRest.setNumber,
    );
  }
}
