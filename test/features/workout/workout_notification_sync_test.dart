import 'package:cr_pro/features/workout/data/workout_notification_sync.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/domain/workout_progress.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_notification_scheduler.dart';

void main() {
  test('sin sesión cancela la tarjeta', () async {
    final scheduler = FakeNotificationScheduler();

    await syncWorkoutNotifications(
      session: null,
      scheduler: scheduler,
      hiveDir: 'C:/hive',
      nowMs: 1000,
    );

    expect(scheduler.ongoingCancelledCount, 1);
  });

  test('publica la siguiente serie completable', () async {
    final scheduler = FakeNotificationScheduler();

    await syncWorkoutNotifications(
      session: _session(
        sets: const [
          ActiveSet(setNumber: 1, completed: true, reps: 10),
          ActiveSet(setNumber: 2, reps: 10),
        ],
      ),
      scheduler: scheduler,
      hiveDir: 'C:/hive',
      nowMs: 1000,
    );

    expect(scheduler.ongoingShown, hasLength(1));
    expect(
      scheduler.ongoingShown.single.body,
      'Siguiente: Remo · serie 2 de 2',
    );
    expect(scheduler.ongoingShown.single.actionOpensApp, isFalse);
    expect(scheduler.restCountdownShown, isEmpty);
  });

  test('sin reps la acción abre la app', () async {
    final scheduler = FakeNotificationScheduler();

    await syncWorkoutNotifications(
      session: _session(sets: const [ActiveSet(setNumber: 1)]),
      scheduler: scheduler,
      hiveDir: 'C:/hive',
      nowMs: 1000,
    );

    expect(
      scheduler.ongoingShown.single.body,
      'Completa las repeticiones de Remo en la app.',
    );
    expect(scheduler.ongoingShown.single.actionOpensApp, isTrue);
  });

  test(
    'muestra la tarjeta de descanso cuando hay un descanso activo',
    () async {
      final scheduler = FakeNotificationScheduler();

      await syncWorkoutNotifications(
        session: _session(
          sets: const [
            ActiveSet(
              setNumber: 1,
              completed: true,
              reps: 10,
              completedAtMs: 0,
              restEndsAtMs: 50000,
            ),
          ],
        ),
        scheduler: scheduler,
        hiveDir: 'C:/hive',
        nowMs: 1000,
      );

      expect(scheduler.restCountdownShown, hasLength(1));
      expect(scheduler.restCountdownShown.single.endsAtMs, 50000);
    },
  );

  test(
    'cancela la tarjeta de descanso anterior si ya no hay descanso',
    () async {
      final scheduler = FakeNotificationScheduler();

      await syncWorkoutNotifications(
        session: _session(sets: const [ActiveSet(setNumber: 1, reps: 10)]),
        scheduler: scheduler,
        hiveDir: 'C:/hive',
        nowMs: 1000,
        previousRest: const RestRef(exerciseId: 'e1', setNumber: 1),
      );

      expect(scheduler.restCountdownCancelled, hasLength(1));
    },
  );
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
