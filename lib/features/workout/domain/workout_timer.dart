int elapsedSecondsAt(int startedAtMs, int nowMs) {
  return ((nowMs - startedAtMs) / 1000).floor().clamp(0, 1 << 31);
}

int remainingSecondsAt(int? endsAtMs, int nowMs) {
  if (endsAtMs == null) {
    return 0;
  }
  return ((endsAtMs - nowMs) / 1000).ceil().clamp(0, 1 << 31);
}

String formatClock(int totalSeconds) {
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}';
}

/// Elapsed workout clock: always hours, minutes and seconds.
///
/// Unlike [formatClock] (used for short rest countdowns), this keeps the hour
/// column visible so a 75-minute session reads `01:15:00` instead of `75:00`.
String formatElapsedClock(int totalSeconds) {
  final safeSeconds = totalSeconds < 0 ? 0 : totalSeconds;
  final hours = safeSeconds ~/ 3600;
  final minutes = (safeSeconds % 3600) ~/ 60;
  final seconds = safeSeconds % 60;
  return '${hours.toString().padLeft(2, '0')}:'
      '${minutes.toString().padLeft(2, '0')}:'
      '${seconds.toString().padLeft(2, '0')}';
}
