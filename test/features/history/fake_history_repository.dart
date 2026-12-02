import 'package:cr_pro/core/errors/app_error.dart';
import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/features/history/domain/history_models.dart';
import 'package:cr_pro/features/history/domain/history_repository.dart';
import 'package:cr_pro/features/history/domain/progress_models.dart';

class FakeHistoryRepository implements HistoryRepository {
  FakeHistoryRepository({
    this.sessions = const [],
    this.details = const {},
    this.progressPoints = const [],
    this.trainedExercises = const [],
    this.comparisons = const {},
  });

  final List<WorkoutSessionSummary> sessions;
  final Map<String, WorkoutSessionDetail> details;
  final List<ExerciseProgressPoint> progressPoints;
  final List<TrainedExerciseSummary> trainedExercises;
  final Map<String, SessionComparison> comparisons;
  int trainedCalls = 0;
  int progressCalls = 0;

  @override
  Future<Result<List<WorkoutSessionSummary>>> fetchSessions({
    String? clientId,
  }) async {
    return Ok(sessions);
  }

  @override
  Future<Result<WorkoutSessionDetail>> fetchSession(String id) async {
    final detail = details[id];
    if (detail == null) {
      return const Failure(ValidationError('No se encontró la sesión.'));
    }
    return Ok(detail);
  }

  @override
  Future<Result<List<ExerciseProgressPoint>>> fetchProgress(
    String exerciseId, {
    String? clientId,
  }) async {
    progressCalls++;
    return Ok(progressPoints);
  }

  @override
  Future<Result<List<TrainedExerciseSummary>>> fetchTrainedExercises() async {
    trainedCalls++;
    return Ok(trainedExercises);
  }

  @override
  Future<Result<SessionComparison>> fetchSessionComparison(
    String sessionId,
  ) async {
    final comparison = comparisons[sessionId];
    if (comparison == null) {
      return const Failure(ValidationError('No se encontró la sesión.'));
    }
    return Ok(comparison);
  }
}
