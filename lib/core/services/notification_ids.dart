const int workoutOngoingNotificationId = 9001;

int restEndNotificationId(String sessionId, String exerciseId, int setNumber) {
  return _stableHash('rest_end|$sessionId|$exerciseId|$setNumber');
}

int restCountdownNotificationId(
  String sessionId,
  String exerciseId,
  int setNumber,
) {
  return _stableHash('rest_card|$sessionId|$exerciseId|$setNumber');
}

int restAlertNotificationId(
  String sessionId,
  String exerciseId,
  int setNumber,
) {
  return _stableHash('rest_alert|$sessionId|$exerciseId|$setNumber');
}

/// The 3-2-1 cue is a single alert with three pulses and a three-ding sound.
/// It only makes sense when at least three seconds of rest remain.
bool shouldScheduleRestAlert({required int endsAtMs, required int nowMs}) {
  return endsAtMs - 3000 > nowMs + 100;
}

int _stableHash(String value) {
  var hash = 0x811c9dc5;
  for (final code in value.codeUnits) {
    hash ^= code;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash;
}
