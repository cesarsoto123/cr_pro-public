import '../../../core/result/result.dart';
import 'catalog_data.dart';
import 'exercise.dart';
import 'muscle_group.dart';

abstract interface class ExerciseRepository {
  Future<Result<CatalogData>> fetchExercises();

  Future<Result<Exercise>> createCustomExercise({
    required String name,
    required MuscleGroup muscleGroup,
  });

  Future<Result<Exercise>> updateCustomExercise({
    required String id,
    required String name,
    required MuscleGroup muscleGroup,
  });

  Future<Result<Exercise>> deactivateExercise(String id);
}
