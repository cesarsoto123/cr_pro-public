class RoutineTargetSet {
  const RoutineTargetSet({
    this.id,
    required this.setNumber,
    this.targetWeightKg,
    required this.targetReps,
    this.targetRir,
    required this.restSeconds,
  });

  static const Object _unset = Object();

  final String? id;
  final int setNumber;
  final double? targetWeightKg;
  final int targetReps;
  final int? targetRir;
  final int restSeconds;

  RoutineTargetSet copyWith({
    String? id,
    int? setNumber,
    Object? targetWeightKg = _unset,
    int? targetReps,
    Object? targetRir = _unset,
    int? restSeconds,
  }) {
    return RoutineTargetSet(
      id: id ?? this.id,
      setNumber: setNumber ?? this.setNumber,
      targetWeightKg: identical(targetWeightKg, _unset)
          ? this.targetWeightKg
          : (targetWeightKg as num?)?.toDouble(),
      targetReps: targetReps ?? this.targetReps,
      targetRir: identical(targetRir, _unset)
          ? this.targetRir
          : (targetRir as num?)?.toInt(),
      restSeconds: restSeconds ?? this.restSeconds,
    );
  }
}
