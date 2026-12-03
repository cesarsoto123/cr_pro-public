import '../../../core/services/notification_service.dart';
import '../domain/workout_progress.dart';
import '../domain/workout_repository.dart';
import '../domain/workout_runtime_store.dart';
import 'workout_notification_sync.dart';

/// Completes the first pending set when the user taps the notification action.
///
/// This is the testable core of the background action; the entrypoint in
/// `workout_notification_background.dart` wires it to the plugin.
Future<void> handleCompleteNextSet({
  required ActiveSessionRepository repository,
  required WorkoutRuntimeStore runtime,
  required NotificationScheduler scheduler,
  required String sessionId,
  required String hiveDir,
  required int nowMs,
}) async {
  final session = await repository.load();
  if (session == null || session.clientSessionId != sessionId) {
    return;
  }

  final closedBefore = await runtime.readClosedSessionId();
  if (closedBefore == sessionId) {
    return;
  }

  final next = nextWorkoutSet(session);
  if (next == null || !canCompleteFromNotification(next.set)) {
    return;
  }

  final result = completeWorkoutSet(
    session: session,
    exerciseId: next.exercise.exerciseId,
    setNumber: next.set.setNumber,
    nowMs: nowMs,
  );
  if (result == null) {
    return;
  }

  await repository.save(result.session);

  final closedAfterSave = await runtime.readClosedSessionId();
  if (closedAfterSave == sessionId) {
    await repository.clear();
    await scheduler.cancelAll();
    return;
  }

  for (final rest in result.previousRests) {
    await scheduler.cancelRestTimer(
      sessionId: sessionId,
      exerciseId: rest.exerciseId,
      setNumber: rest.setNumber,
    );
  }

  await scheduler.scheduleRestTimer(
    sessionId: sessionId,
    exerciseId: next.exercise.exerciseId,
    setNumber: next.set.setNumber,
    endsAtMs: result.restEndsAtMs,
  );

  // The cue must also reach the user when they return to the app before the
  // rest ends, so it is scheduled regardless of the foreground flag.
  await scheduler.scheduleRestCountdownAlert(
    sessionId: sessionId,
    exerciseId: next.exercise.exerciseId,
    setNumber: next.set.setNumber,
    endsAtMs: result.restEndsAtMs,
    body: '${next.exercise.name} · serie ${next.set.setNumber}',
  );

  await syncWorkoutNotifications(
    session: result.session,
    scheduler: scheduler,
    hiveDir: hiveDir,
    nowMs: nowMs,
  );

  final closedAfter = await runtime.readClosedSessionId();
  if (closedAfter == sessionId) {
    await repository.clear();
    await scheduler.cancelAll();
  }
}
