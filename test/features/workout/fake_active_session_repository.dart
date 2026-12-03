import 'dart:async';

import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/domain/workout_repository.dart';

class FakeActiveSessionRepository implements ActiveSessionRepository {
  ActiveSession? session;
  int saveCount = 0;

  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<ActiveSession?> load() async => session;

  @override
  Future<void> save(ActiveSession session) async {
    saveCount++;
    this.session = session;
    _changes.add(null);
  }

  @override
  Future<void> clear() async {
    session = null;
    _changes.add(null);
  }

  void dispose() => _changes.close();
}
