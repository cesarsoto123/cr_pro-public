import '../../../core/result/result.dart';
import 'workout_models.dart';

abstract interface class ActiveSessionRepository {
  Future<ActiveSession?> load();

  Future<void> save(ActiveSession session);

  Future<void> clear();
}

abstract interface class GhostRepository {
  Future<Result<List<GhostSet>>> fetchLastLogs(String exerciseId);
}
