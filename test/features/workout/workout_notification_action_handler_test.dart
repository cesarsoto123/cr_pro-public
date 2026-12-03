import 'package:cr_pro/features/workout/data/workout_notification_action_handler.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_active_session_repository.dart';
import 'fake_notification_scheduler.dart';
import 'fake_workout_runtime_store.dart';

void main() {
  test('completa la siguiente serie y programa descanso y 3-2-1', () async {
    final repository = FakeActiveSessionRepository()
      ..session = _session(
        sets: const [
          ActiveSet(setNumber: 1, reps: 10),
          ActiveSet(setNumber: 2, reps: 10),
        ],
      );
    final runtime = FakeWorkoutRuntimeStore()..foreground = false;
    final scheduler = FakeNotificationScheduler();

    await handleCompleteNextSet(
      repository: repository,
      runtime: runtime,
      scheduler: scheduler,
      sessionId: 's1',
      hiveDir: 'C:/hive',
      nowMs: 1000,
    );

    final sets = repository.session!.exercises.first.sets;
    expect(sets[0].completed, isTrue);
    expect(sets[1].completed, isFalse);
    expect(scheduler.scheduled, hasLength(1));
    expect(scheduler.alertsScheduled, hasLength(1));
    expect(scheduler.ongoingShown, hasLength(1));
    expect(scheduler.restCountdownShown, hasLength(1));
  });

  test('programa 3-2-1 también con foreground true', () async {
    final repository = FakeActiveSessionRepository()
      ..session = _session(
        sets: const [
          ActiveSet(setNumber: 1, reps: 10),
          ActiveSet(setNumber: 2, reps: 10),
        ],
      );
    final runtime = FakeWorkoutRuntimeStore()..foreground = true;
    final scheduler = FakeNotificationScheduler();

    await handleCompleteNextSet(
      repository: repository,
      runtime: runtime,
      scheduler: scheduler,
      sessionId: 's1',
      hiveDir: 'C:/hive',
      nowMs: 1000,
    );

    expect(repository.session!.exercises.first.sets.first.completed, isTrue);
    expect(scheduler.scheduled, hasLength(1));
    expect(scheduler.alertsScheduled, hasLength(1));
  });

  test('no completa una serie sin repeticiones', () async {
    final repository = FakeActiveSessionRepository()
      ..session = _session(sets: const [ActiveSet(setNumber: 1)]);
    final runtime = FakeWorkoutRuntimeStore();
    final scheduler = FakeNotificationScheduler();

    await handleCompleteNextSet(
      repository: repository,
      runtime: runtime,
      scheduler: scheduler,
      sessionId: 's1',
      hiveDir: 'C:/hive',
      nowMs: 1000,
    );

    expect(repository.saveCount, 0);
    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.ongoingShown, isEmpty);
  });

  test('ignora una sesión que no coincide', () async {
    final repository = FakeActiveSessionRepository()
      ..session = _session(sets: const [ActiveSet(setNumber: 1, reps: 10)]);
    final runtime = FakeWorkoutRuntimeStore();
    final scheduler = FakeNotificationScheduler();

    await handleCompleteNextSet(
      repository: repository,
      runtime: runtime,
      scheduler: scheduler,
      sessionId: 'otra',
      hiveDir: 'C:/hive',
      nowMs: 1000,
    );

    expect(repository.saveCount, 0);
    expect(scheduler.ongoingShown, isEmpty);
  });

  test('ignora una sesión con lápida', () async {
    final repository = FakeActiveSessionRepository()
      ..session = _session(sets: const [ActiveSet(setNumber: 1, reps: 10)]);
    final runtime = FakeWorkoutRuntimeStore()..closedSessionId = 's1';
    final scheduler = FakeNotificationScheduler();

    await handleCompleteNextSet(
      repository: repository,
      runtime: runtime,
      scheduler: scheduler,
      sessionId: 's1',
      hiveDir: 'C:/hive',
      nowMs: 1000,
    );

    expect(repository.saveCount, 0);
    expect(scheduler.ongoingShown, isEmpty);
  });

  test('dos acciones seguidas completan dos series distintas', () async {
    final repository = FakeActiveSessionRepository()
      ..session = _session(
        sets: const [
          ActiveSet(setNumber: 1, reps: 10),
          ActiveSet(setNumber: 2, reps: 10),
        ],
      );
    final runtime = FakeWorkoutRuntimeStore()..foreground = false;
    final scheduler = FakeNotificationScheduler();

    await handleCompleteNextSet(
      repository: repository,
      runtime: runtime,
      scheduler: scheduler,
      sessionId: 's1',
      hiveDir: 'C:/hive',
      nowMs: 1000,
    );
    await handleCompleteNextSet(
      repository: repository,
      runtime: runtime,
      scheduler: scheduler,
      sessionId: 's1',
      hiveDir: 'C:/hive',
      nowMs: 2000,
    );

    final sets = repository.session!.exercises.first.sets;
    expect(sets[0].completed, isTrue);
    expect(sets[1].completed, isTrue);
    expect(scheduler.scheduled, hasLength(2));
  });
}

ActiveSession _session({required List<ActiveSet> sets}) {
  return ActiveSession(
    clientSessionId: 's1',
    title: 'Pull PPL',
    startedAtMs: 0,
    exercises: [
      ActiveExercise(exerciseId: 'e1', name: 'Remo', sortOrder: 1, sets: sets),
    ],
  );
}
