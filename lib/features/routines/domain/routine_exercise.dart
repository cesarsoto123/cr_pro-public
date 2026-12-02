import 'routine_target_set.dart';

class RoutineExercise {
  const RoutineExercise({
    this.id,
    required this.exerciseId,
    required this.exerciseName,
    required this.sortOrder,
    required this.sets,
  });

  final String? id;
  final String exerciseId;
  final String exerciseName;
  final int sortOrder;
  final List<RoutineTargetSet> sets;

  RoutineExercise copyWith({
    String? id,
    String? exerciseId,
    String? exerciseName,
    int? sortOrder,
    List<RoutineTargetSet>? sets,
  }) {
    return RoutineExercise(
      id: id ?? this.id,
      exerciseId: exerciseId ?? this.exerciseId,
      exerciseName: exerciseName ?? this.exerciseName,
      sortOrder: sortOrder ?? this.sortOrder,
      sets: sets ?? this.sets,
    );
  }
}
