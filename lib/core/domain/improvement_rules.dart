abstract final class ImprovementRules {
  static bool isImprovement({
    required double previousWeightKg,
    required int previousReps,
    required double weightKg,
    required int reps,
  }) {
    if (weightKg > previousWeightKg) {
      return true;
    }
    return weightKg == previousWeightKg && reps > previousReps;
  }
}
