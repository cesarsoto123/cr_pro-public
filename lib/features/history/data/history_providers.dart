import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/supabase_client_provider.dart';
import '../../../core/result/result.dart';
import '../domain/history_models.dart';
import '../domain/history_repository.dart';
import '../domain/progress_models.dart';
import 'supabase_history_repository.dart';

final historyRepositoryProvider = Provider<HistoryRepository>((ref) {
  return SupabaseHistoryRepository(ref.watch(supabaseClientProvider));
});

final historyListProvider =
    FutureProvider.family<List<WorkoutSessionSummary>, String?>((
      ref,
      clientId,
    ) async {
      final result = await ref
          .watch(historyRepositoryProvider)
          .fetchSessions(clientId: clientId);
      return switch (result) {
        Ok(value: final sessions) => sessions,
        Failure(error: final error) => throw error,
      };
    });

final historyDetailProvider =
    FutureProvider.family<WorkoutSessionDetail, String>((ref, id) async {
      final result = await ref
          .watch(historyRepositoryProvider)
          .fetchSession(id);
      return switch (result) {
        Ok(value: final detail) => detail,
        Failure(error: final error) => throw error,
      };
    });

final progressProvider =
    FutureProvider.family<
      List<ExerciseProgressPoint>,
      ({String exerciseId, String? clientId})
    >((ref, args) async {
      final result = await ref
          .watch(historyRepositoryProvider)
          .fetchProgress(args.exerciseId, clientId: args.clientId);
      return switch (result) {
        Ok(value: final points) => points,
        Failure(error: final error) => throw error,
      };
    });

final trainedExercisesProvider = FutureProvider<List<TrainedExerciseSummary>>((
  ref,
) async {
  final result = await ref
      .watch(historyRepositoryProvider)
      .fetchTrainedExercises();
  return switch (result) {
    Ok(value: final exercises) => exercises,
    Failure(error: final error) => throw error,
  };
});

final sessionComparisonProvider =
    FutureProvider.family<SessionComparison, String>((ref, sessionId) async {
      final result = await ref
          .watch(historyRepositoryProvider)
          .fetchSessionComparison(sessionId);
      return switch (result) {
        Ok(value: final comparison) => comparison,
        Failure(error: final error) => throw error,
      };
    });
