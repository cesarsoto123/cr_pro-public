import 'history_models.dart';

/// One exercise the user has trained, with the latest two sessions summarized
/// for the Progreso list.
class TrainedExerciseSummary {
  const TrainedExerciseSummary({
    required this.exerciseId,
    required this.name,
    required this.muscleGroup,
    required this.lastTrainedAt,
    required this.bestWeightKg,
    required this.bestWeightReps,
    required this.bestReps,
    required this.bestRepsWeightKg,
    this.deltaWeightKg,
    this.deltaReps,
  });

  final String exerciseId;
  final String name;
  final String muscleGroup;
  final DateTime lastTrainedAt;
  final double bestWeightKg;
  final int bestWeightReps;
  final int bestReps;
  final double bestRepsWeightKg;
  final double? deltaWeightKg;
  final int? deltaReps;
}

/// Previous values for one set, used by the session detail.
class ComparisonValues {
  const ComparisonValues({
    this.previousWeightKg,
    this.previousReps,
    this.previousRir,
    this.previousDate,
  });

  final double? previousWeightKg;
  final int? previousReps;
  final int? previousRir;
  final DateTime? previousDate;
}

/// A finished session plus the previous values for each set.
class SessionComparison {
  const SessionComparison({required this.detail, required this.previousBySet});

  final WorkoutSessionDetail detail;
  final Map<String, ComparisonValues> previousBySet;

  static String keyFor(String exerciseId, int setNumber) =>
      '$exerciseId|$setNumber';

  ComparisonValues? previousFor(String exerciseId, int setNumber) =>
      previousBySet[keyFor(exerciseId, setNumber)];
}
