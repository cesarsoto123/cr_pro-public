import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/domain/workout_repository.dart';

class FakeActiveSessionRepository implements ActiveSessionRepository {
  ActiveSession? session;
  int saveCount = 0;

  @override
  Future<ActiveSession?> load() async => session;

  @override
  Future<void> save(ActiveSession session) async {
    saveCount++;
    this.session = session;
  }

  @override
  Future<void> clear() async {
    session = null;
  }
}
