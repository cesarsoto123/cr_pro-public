import 'package:cr_pro/core/errors/app_error.dart';
import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/features/exercises/domain/catalog_data.dart';
import 'package:cr_pro/features/exercises/domain/exercise.dart';
import 'package:cr_pro/features/exercises/domain/exercise_repository.dart';
import 'package:cr_pro/features/exercises/domain/muscle_group.dart';

class FakeExerciseRepository implements ExerciseRepository {
  FakeExerciseRepository({List<Exercise>? exercises})
    : exercises = exercises ?? [..._defaultExercises];

  static const List<Exercise> _defaultExercises = [
    Exercise(
      id: 'e1',
      name: 'Press de banca',
      muscleGroup: MuscleGroup.pecho,
      isCustom: false,
      isActive: true,
    ),
    Exercise(
      id: 'e2',
      name: 'Sentadilla libre',
      muscleGroup: MuscleGroup.cuadriceps,
      isCustom: false,
      isActive: true,
    ),
    Exercise(
      id: 'e3',
      name: 'Remo con barra',
      muscleGroup: MuscleGroup.espalda,
      isCustom: false,
      isActive: true,
    ),
    Exercise(
      id: 'c1',
      name: 'Curl personalizado',
      muscleGroup: MuscleGroup.biceps,
      isCustom: true,
      isActive: true,
    ),
  ];

  List<Exercise> exercises;
  int _nextId = 1;

  @override
  Future<Result<CatalogData>> fetchExercises() async {
    return Ok(
      CatalogData(
        exercises: exercises.where((exercise) => exercise.isActive).toList(),
        fromCache: false,
      ),
    );
  }

  @override
  Future<Result<Exercise>> createCustomExercise({
    required String name,
    required MuscleGroup muscleGroup,
  }) async {
    final exercise = Exercise(
      id: 'custom-${_nextId++}',
      name: name.trim(),
      muscleGroup: muscleGroup,
      isCustom: true,
      isActive: true,
    );
    exercises = [...exercises, exercise];
    return Ok(exercise);
  }

  @override
  Future<Result<Exercise>> updateCustomExercise({
    required String id,
    required String name,
    required MuscleGroup muscleGroup,
  }) async {
    final index = exercises.indexWhere((exercise) => exercise.id == id);
    if (index == -1) {
      return const Failure(
        PermissionError('No puedes modificar este ejercicio.'),
      );
    }

    final updated = exercises[index].copyWith(
      name: name.trim(),
      muscleGroup: muscleGroup,
    );
    final next = [...exercises]..[index] = updated;
    exercises = next;
    return Ok(updated);
  }

  @override
  Future<Result<Exercise>> deactivateExercise(String id) async {
    final index = exercises.indexWhere((exercise) => exercise.id == id);
    if (index == -1) {
      return const Failure(
        PermissionError('No puedes desactivar este ejercicio.'),
      );
    }

    final updated = exercises[index].copyWith(isActive: false);
    final next = [...exercises]..[index] = updated;
    exercises = next;
    return Ok(updated);
  }
}
