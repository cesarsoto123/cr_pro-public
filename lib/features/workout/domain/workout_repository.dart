import '../../../core/result/result.dart';
import 'workout_models.dart';

abstract interface class ActiveSessionRepository {
  /// Emits when the stored session changes, including writes from another
  /// isolate (the notification action).
  Stream<void> get changes;

  Future<ActiveSession?> load();

  Future<void> save(ActiveSession session);

  Future<void> clear();
}

abstract interface class GhostRepository {
  Future<Result<List<GhostSet>>> fetchLastLogs(String exerciseId);
}
