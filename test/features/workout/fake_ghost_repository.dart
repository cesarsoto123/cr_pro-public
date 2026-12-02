import 'package:cr_pro/core/errors/app_error.dart';
import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/domain/workout_repository.dart';

class FakeGhostRepository implements GhostRepository {
  FakeGhostRepository({
    this.ghosts = const [],
    this.failure,
    this.thrown,
    this.delay = Duration.zero,
  });

  List<GhostSet> ghosts;
  AppError? failure;
  Object? thrown;
  Duration delay;

  @override
  Future<Result<List<GhostSet>>> fetchLastLogs(String exerciseId) async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
    if (thrown != null) {
      throw thrown!;
    }
    if (failure != null) {
      return Failure(failure!);
    }
    return Ok(ghosts);
  }
}
