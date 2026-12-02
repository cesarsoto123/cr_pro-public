class WorkoutSessionSummary {
  const WorkoutSessionSummary({
    required this.id,
    required this.title,
    this.routineId,
    required this.startTime,
    required this.durationSeconds,
    required this.tonnageKg,
    required this.setCount,
  });

  final String id;
  final String title;
  final String? routineId;
  final DateTime startTime;
  final int durationSeconds;
  final double tonnageKg;
  final int setCount;
}

class WorkoutLogEntry {
  const WorkoutLogEntry({
    required this.exerciseId,
    required this.exerciseName,
    required this.setNumber,
    required this.weightKg,
    required this.reps,
    this.rir,
    this.restSeconds,
    required this.completedAt,
  });

  final String exerciseId;
  final String exerciseName;
  final int setNumber;
  final double weightKg;
  final int reps;
  final int? rir;
  final int? restSeconds;
  final DateTime completedAt;
}

class WorkoutSessionDetail {
  const WorkoutSessionDetail({required this.summary, required this.logs});

  final WorkoutSessionSummary summary;
  final List<WorkoutLogEntry> logs;
}

class ExerciseProgressPoint {
  const ExerciseProgressPoint({
    required this.sessionId,
    required this.date,
    required this.maxWeightKg,
    required this.volumeKg,
    this.bestWeightReps = 0,
    this.bestReps = 0,
    this.bestRepsWeightKg = 0,
    this.sessionTitle = '',
    this.durationSeconds = 0,
  });

  final String sessionId;
  final DateTime date;

  /// Best weight of the session. Ties are resolved by the most reps.
  final double maxWeightKg;

  final double volumeKg;

  /// Reps performed at [maxWeightKg].
  final int bestWeightReps;

  /// Best rep count of the session. Ties are resolved by the most weight.
  final int bestReps;

  /// Weight at [bestReps].
  final double bestRepsWeightKg;

  final String sessionTitle;
  final int durationSeconds;
}
