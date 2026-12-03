/// Small shared flags stored next to the active workout session.
///
/// [foreground] records whether the app is in the foreground. The 3-2-1 cue no
/// longer depends on it: it is scheduled in both states. The flag remains shared
/// for future notification actions.
/// [closedSessionId] is a tombstone: a late action must not revive a session
/// that was already finished or discarded.
abstract interface class WorkoutRuntimeStore {
  Future<void> setForeground(bool value);

  Future<bool> readForeground();

  Future<void> markClosed(String sessionId);

  Future<String?> readClosedSessionId();
}
