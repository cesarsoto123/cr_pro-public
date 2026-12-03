/// Small shared flags stored next to the active workout session.
///
/// [foreground] tells the notification action isolate whether the app is in the
/// foreground, so it can decide whether to schedule the 3-2-1 alerts.
/// [closedSessionId] is a tombstone: a late action must not revive a session
/// that was already finished or discarded.
abstract interface class WorkoutRuntimeStore {
  Future<void> setForeground(bool value);

  Future<bool> readForeground();

  Future<void> markClosed(String sessionId);

  Future<String?> readClosedSessionId();
}
