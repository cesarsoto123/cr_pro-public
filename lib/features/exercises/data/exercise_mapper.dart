import '../domain/exercise.dart';
import '../domain/muscle_group.dart';

abstract final class ExerciseMapper {
  static Exercise fromMap(Map<String, dynamic> map) {
    return Exercise(
      id: map['id'] as String,
      name: map['name'] as String? ?? '',
      muscleGroup: MuscleGroup.fromDb(map['muscle_group'] as String? ?? 'Otro'),
      isCustom: map['is_custom'] as bool? ?? false,
      isActive: map['is_active'] as bool? ?? true,
    );
  }

  static Map<String, dynamic> toMap(Exercise exercise) {
    return {
      'id': exercise.id,
      'name': exercise.name,
      'muscle_group': exercise.muscleGroup.dbValue,
      'is_custom': exercise.isCustom,
      'is_active': exercise.isActive,
    };
  }
}
