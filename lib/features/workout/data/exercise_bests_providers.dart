import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/supabase_client_provider.dart';
import '../../../core/result/result.dart';
import '../domain/exercise_best.dart';
import '../domain/exercise_bests_repository.dart';
import 'supabase_exercise_bests_repository.dart';

final exerciseBestsRepositoryProvider = Provider<ExerciseBestsRepository>((
  ref,
) {
  return SupabaseExerciseBestsRepository(ref.watch(supabaseClientProvider));
});

/// Clave estable para la familia: IDs únicos, ordenados y unidos por coma.
String exerciseBestsKey(Iterable<String> exerciseIds) {
  final ids = exerciseIds.toSet().toList()..sort();
  return ids.join(',');
}

final exerciseBestsProvider = FutureProvider.autoDispose
    .family<List<ExerciseBest>, String>((ref, idsKey) async {
      final ids = idsKey.isEmpty ? const <String>[] : idsKey.split(',');
      final result = await ref
          .watch(exerciseBestsRepositoryProvider)
          .fetchBests(ids);

      return switch (result) {
        Ok(value: final bests) => bests,
        Failure(error: final error) => throw error,
      };
    });
