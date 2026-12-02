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
