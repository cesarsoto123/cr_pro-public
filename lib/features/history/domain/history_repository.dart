import '../../../core/result/result.dart';
import 'history_models.dart';
import 'progress_models.dart';

abstract interface class HistoryRepository {
  Future<Result<List<WorkoutSessionSummary>>> fetchSessions({String? clientId});

  Future<Result<WorkoutSessionDetail>> fetchSession(String id);

  Future<Result<List<ExerciseProgressPoint>>> fetchProgress(
    String exerciseId, {
    String? clientId,
  });

  Future<Result<List<TrainedExerciseSummary>>> fetchTrainedExercises();

  Future<Result<SessionComparison>> fetchSessionComparison(String sessionId);
}
