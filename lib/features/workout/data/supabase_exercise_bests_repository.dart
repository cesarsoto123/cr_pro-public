import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../domain/exercise_best.dart';
import '../domain/exercise_bests_repository.dart';

class SupabaseExerciseBestsRepository implements ExerciseBestsRepository {
  SupabaseExerciseBestsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<List<ExerciseBest>>> fetchBests(
    List<String> exerciseIds,
  ) async {
    if (exerciseIds.isEmpty) {
      return const Ok<List<ExerciseBest>>([]);
    }

    try {
      final response = await _client.rpc(
        'get_exercise_bests',
        params: {'p_exercise_ids': exerciseIds},
      );
      return Ok(mapRows(response));
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  static List<ExerciseBest> mapRows(Object? response) {
    if (response is! List) {
      return const [];
    }

    return List.unmodifiable([
      for (final row in response)
        if (row is Map) ExerciseBest.fromMap(Map<String, dynamic>.from(row)),
    ]);
  }
}
