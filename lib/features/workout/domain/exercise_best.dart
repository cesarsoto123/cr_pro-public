class ExerciseBest {
  const ExerciseBest({
    required this.exerciseId,
    required this.maxWeightKg,
    required this.repsAtMaxWeight,
    required this.maxReps,
    required this.weightAtMaxReps,
  });

  final String exerciseId;
  final double maxWeightKg;
  final int repsAtMaxWeight;
  final int maxReps;
  final double weightAtMaxReps;

  factory ExerciseBest.fromMap(Map<String, dynamic> map) {
    return ExerciseBest(
      exerciseId: map['exercise_id'] as String? ?? '',
      maxWeightKg: (map['max_weight_kg'] as num?)?.toDouble() ?? 0,
      repsAtMaxWeight: (map['reps_at_max_weight'] as num?)?.toInt() ?? 0,
      maxReps: (map['max_reps'] as num?)?.toInt() ?? 0,
      weightAtMaxReps: (map['weight_at_max_reps'] as num?)?.toDouble() ?? 0,
    );
  }
}
