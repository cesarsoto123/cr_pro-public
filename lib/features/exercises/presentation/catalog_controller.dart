import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result/result.dart';
import '../data/exercise_providers.dart';
import '../domain/catalog_data.dart';
import '../domain/exercise.dart';
import '../domain/muscle_group.dart';

class CatalogController extends AsyncNotifier<CatalogData> {
  @override
  Future<CatalogData> build() async {
    final result = await ref.read(exerciseRepositoryProvider).fetchExercises();
    return switch (result) {
      Ok(value: final data) => data,
      Failure(error: final error) => throw error,
    };
  }

  Future<Result<Exercise>> createExercise({
    required String name,
    required MuscleGroup muscleGroup,
  }) async {
    final result = await ref
        .read(exerciseRepositoryProvider)
        .createCustomExercise(name: name, muscleGroup: muscleGroup);
    if (result is Ok<Exercise>) {
      ref.invalidateSelf();
    }
    return result;
  }

  Future<Result<Exercise>> updateExercise({
    required String id,
    required String name,
    required MuscleGroup muscleGroup,
  }) async {
    final result = await ref
        .read(exerciseRepositoryProvider)
        .updateCustomExercise(id: id, name: name, muscleGroup: muscleGroup);
    if (result is Ok<Exercise>) {
      ref.invalidateSelf();
    }
    return result;
  }

  Future<Result<Exercise>> deactivateExercise(String id) async {
    final result = await ref
        .read(exerciseRepositoryProvider)
        .deactivateExercise(id);
    if (result is Ok<Exercise>) {
      ref.invalidateSelf();
    }
    return result;
  }
}

final catalogProvider = AsyncNotifierProvider<CatalogController, CatalogData>(
  CatalogController.new,
);
