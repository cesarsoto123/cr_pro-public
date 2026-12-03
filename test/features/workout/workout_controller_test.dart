import 'dart:async';

import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/core/services/notification_providers.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/exercises/domain/exercise.dart';
import 'package:cr_pro/features/history/data/history_providers.dart';
import 'package:cr_pro/features/exercises/domain/muscle_group.dart';
import 'package:cr_pro/features/routines/domain/routine_exercise.dart';
import 'package:cr_pro/features/routines/domain/routine_target_set.dart';
import 'package:cr_pro/features/routines/domain/routine_template.dart';
import 'package:cr_pro/features/workout/data/finish_providers.dart';
import 'package:cr_pro/features/workout/data/workout_providers.dart';
import 'package:cr_pro/features/workout/domain/finish_models.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/presentation/workout_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth_repository.dart';
import '../history/fake_history_repository.dart';
import 'fake_active_session_repository.dart';
import 'fake_finish_repository.dart';
import 'fake_ghost_repository.dart';
import 'fake_notification_scheduler.dart';
import 'fake_workout_runtime_store.dart';

void main() {
  late FakeActiveSessionRepository sessions;
  late FakeNotificationScheduler scheduler;
  late FakeWorkoutRuntimeStore runtime;
  late FakeGhostRepository ghosts;
  late FakeFinishRepository finish;
  late FakeHistoryRepository history;
  late FakeAuthRepository auth;
  late ProviderContainer container;

  setUp(() {
    auth = FakeAuthRepository(initialUserId: 'user-1');
    sessions = FakeActiveSessionRepository();
    scheduler = FakeNotificationScheduler();
    runtime = FakeWorkoutRuntimeStore();
    ghosts = FakeGhostRepository(
      ghosts: const [GhostSet(setNumber: 1, weightKg: 60, reps: 10, rir: 2)],
    );
    finish = FakeFinishRepository();
    history = FakeHistoryRepository();

    container = ProviderContainer(
      overrides: [
        activeSessionRepositoryProvider.overrideWithValue(sessions),
        workoutRuntimeStoreProvider.overrideWithValue(runtime),
        notificationSchedulerProvider.overrideWithValue(scheduler),
        ghostRepositoryProvider.overrideWithValue(ghosts),
        finishRepositoryProvider.overrideWithValue(finish),
        historyRepositoryProvider.overrideWithValue(history),
        authRepositoryProvider.overrideWithValue(auth),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    auth.dispose();
  });

  test('inicia una sesión libre y agrega ejercicios y series', () async {
    await container.read(workoutProvider.future);
    final controller = container.read(workoutProvider.notifier);

    await controller.startFreestyle();
    expect(container.read(workoutProvider).value, isNotNull);
    expect(scheduler.permissionRequested, isTrue);

    await controller.addExercise(
      const Exercise(
        id: 'e1',
        name: 'Press de banca',
        muscleGroup: MuscleGroup.pecho,
        isCustom: false,
        isActive: true,
      ),
    );

    var session = container.read(workoutProvider).value!;
    expect(session.exercises, hasLength(1));
    expect(session.exercises.single.sets.single.weightKg, 60);

    await controller.addSet('e1');
    session = container.read(workoutProvider).value!;
    expect(session.exercises.single.sets, hasLength(2));
  });

  test('cada guardado actualiza updatedAtMs', () async {
    await container.read(workoutProvider.future);
    final controller = container.read(workoutProvider.notifier);
    final before = DateTime.now().millisecondsSinceEpoch;

    await controller.startFreestyle();

    expect(sessions.session!.updatedAtMs, isNotNull);
    expect(sessions.session!.updatedAtMs!, greaterThanOrEqualTo(before));
  });

  test('reloadFromStorage reemplaza un snapshot más nuevo', () async {
    await container.read(workoutProvider.future);
    final controller = container.read(workoutProvider.notifier);
    await controller.startFreestyle();

    final newer = sessions.session!.copyWith(
      updatedAtMs: DateTime.now().millisecondsSinceEpoch + 10000,
    );
    sessions.session = newer;

    await controller.reloadFromStorage();

    expect(
      container.read(workoutProvider).value!.updatedAtMs,
      newer.updatedAtMs,
    );
  });

  test('publica el permiso de notificaciones denegado', () async {
    scheduler.permissionResult = false;
    await container.read(workoutProvider.future);

    await container.read(workoutProvider.notifier).startFreestyle();

    expect(container.read(notificationPermissionProvider), isFalse);
  });

  test('descartar escribe la lápida y cancela notificaciones', () async {
    await container.read(workoutProvider.future);
    final controller = container.read(workoutProvider.notifier);
    await controller.startFreestyle();
    final sessionId = sessions.session!.clientSessionId;

    await controller.discard();

    expect(runtime.closedSessionId, sessionId);
    expect(scheduler.cancelAllCalled, isTrue);
  });

  test('cada serie nueva recibe un clientSetId único', () async {
    await container.read(workoutProvider.future);
    final controller = container.read(workoutProvider.notifier);
    await controller.startFreestyle();
    await controller.addExercise(_exercise());
    await controller.addSet('e1');

    final sets = container.read(workoutProvider).value!.exercises.single.sets;
    expect(sets.every((set) => set.clientSetId != null), isTrue);
    expect(sets.map((set) => set.clientSetId).toSet(), hasLength(2));
  });

  test('una sesión antigua sin ids se normaliza y se guarda una vez', () async {
    sessions.session = const ActiveSession(
      clientSessionId: 'legacy',
      title: 'Libre',
      userId: 'user-1',
      startedAtMs: 1000,
      exercises: [
        ActiveExercise(
          exerciseId: 'e1',
          name: 'Press',
          sortOrder: 1,
          sets: [ActiveSet(setNumber: 1)],
        ),
      ],
    );

    final loaded = await container.read(workoutProvider.future);
    expect(loaded!.exercises.single.sets.single.clientSetId, isNotNull);
    expect(sessions.saveCount, 1);
    expect(
      sessions.session!.exercises.single.sets.single.clientSetId,
      isNotNull,
    );
  });

  test('si falla la escritura de ids, la sesión sigue cargando', () async {
    final failing = _SaveFailingRepository()
      ..session = const ActiveSession(
        clientSessionId: 'legacy-save-fails',
        title: 'Libre',
        userId: 'user-1',
        startedAtMs: 1000,
        exercises: [
          ActiveExercise(
            exerciseId: 'e1',
            name: 'Press',
            sortOrder: 1,
            sets: [ActiveSet(setNumber: 1)],
          ),
        ],
      );
    final failingContainer = ProviderContainer(
      overrides: [activeSessionRepositoryProvider.overrideWithValue(failing)],
    );
    addTearDown(failingContainer.dispose);

    final loaded = await failingContainer.read(workoutProvider.future);
    expect(loaded!.exercises.single.sets.single.clientSetId, isNotNull);
  });

  test('ActiveSet conserva el id al copiar y serializar', () {
    const set = ActiveSet(setNumber: 1, clientSetId: 'set-1');
    expect(set.copyWith(reps: 8).clientSetId, 'set-1');
    expect(ActiveSet.fromMap(set.toMap()).clientSetId, 'set-1');
  });

  test('marca una serie, programa descanso y descarta', () async {
    await container.read(workoutProvider.future);
    final controller = container.read(workoutProvider.notifier);

    await controller.startFreestyle();
    await controller.addExercise(
      const Exercise(
        id: 'e1',
        name: 'Press de banca',
        muscleGroup: MuscleGroup.pecho,
        isCustom: false,
        isActive: true,
      ),
    );

    await controller.toggleSet('e1', 1, true);
    final set = container
        .read(workoutProvider)
        .value!
        .exercises
        .single
        .sets
        .single;

    expect(set.completed, isTrue);
    expect(set.restEndsAtMs, isNotNull);
    expect(scheduler.scheduled, hasLength(1));
    expect(scheduler.alertsScheduled, hasLength(1));

    await controller.adjustRest('e1', 1, 30);
    expect(scheduler.scheduled, hasLength(2));
    expect(scheduler.alertsScheduled, hasLength(2));
    expect(
      scheduler.alertsScheduled.last.endsAtMs,
      greaterThan(scheduler.alertsScheduled.first.endsAtMs),
    );

    await controller.discard();
    expect(container.read(workoutProvider).value, isNull);
    expect(sessions.session, isNull);
    expect(scheduler.cancelAllCalled, isTrue);
  });

  test(
    'una edición tardía no desmarca la serie y finish guarda las tres',
    () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      sessions.session = ActiveSession(
        clientSessionId: 'session-stale',
        title: 'Empuje',
        userId: 'user-1',
        startedAtMs: 1000,
        exercises: [
          ActiveExercise(
            exerciseId: 'e1',
            name: 'Press de banca',
            sortOrder: 1,
            sets: [
              ActiveSet(
                setNumber: 1,
                weightKg: 60,
                reps: 10,
                completed: true,
                completedAtMs: now,
                restEndsAtMs: now + 60000,
              ),
            ],
          ),
          ActiveExercise(
            exerciseId: 'e2',
            name: 'Press inclinado',
            sortOrder: 2,
            sets: [
              ActiveSet(
                setNumber: 1,
                weightKg: 40,
                reps: 10,
                completed: true,
                completedAtMs: now,
                restEndsAtMs: now + 60000,
              ),
            ],
          ),
          ActiveExercise(
            exerciseId: 'e3',
            name: 'Press militar',
            sortOrder: 3,
            sets: [
              ActiveSet(
                setNumber: 1,
                weightKg: 30,
                reps: 10,
                completed: true,
                completedAtMs: now,
                restEndsAtMs: now + 60000,
              ),
            ],
          ),
        ],
      );
      await container.read(workoutProvider.future);
      final controller = container.read(workoutProvider.notifier);
      final restBefore = container
          .read(workoutProvider)
          .value!
          .exercises[1]
          .sets
          .single
          .restEndsAtMs;

      // A field edit built before the check arrives after it, with
      // completed=false. It must not undo the completion or its rest timer.
      await controller.updateSet(
        'e2',
        1,
        const ActiveSet(setNumber: 1, weightKg: 45, reps: 10, rir: 3),
      );

      final updated = container
          .read(workoutProvider)
          .value!
          .exercises[1]
          .sets
          .single;
      expect(updated.completed, isTrue);
      expect(updated.completedAtMs, isNotNull);
      expect(updated.restEndsAtMs, restBefore);
      expect(updated.weightKg, 45);
      expect(updated.rir, 3);

      final result = await controller.finish(choice: FinishChoice.saveValues);
      expect(result, isA<Ok<FinishResult>>());
      final logs = finish.lastRequest!.logs;
      expect(logs, hasLength(3));
      expect(
        logs.map((log) => log['exercise_id']),
        containsAll(<String>['e1', 'e2', 'e3']),
      );
    },
  );

  test('finalizar invalida ejercicios entrenados y progreso', () async {
    sessions.session = const ActiveSession(
      clientSessionId: 'session-finish',
      title: 'Empuje',
      userId: 'user-1',
      startedAtMs: 1000,
      exercises: [
        ActiveExercise(
          exerciseId: 'e1',
          name: 'Press de banca',
          sortOrder: 1,
          sets: [
            ActiveSet(setNumber: 1, weightKg: 60, reps: 10, completed: true),
          ],
        ),
      ],
    );
    await container.read(workoutProvider.future);

    await container.read(trainedExercisesProvider.future);
    await container.read(
      progressProvider((exerciseId: 'e1', clientId: null)).future,
    );
    expect(history.trainedCalls, 1);
    expect(history.progressCalls, 1);

    final result = await container
        .read(workoutProvider.notifier)
        .finish(choice: FinishChoice.saveValues);
    expect(result, isA<Ok<FinishResult>>());

    await container.read(trainedExercisesProvider.future);
    await container.read(
      progressProvider((exerciseId: 'e1', clientId: null)).future,
    );
    expect(history.trainedCalls, 2);
    expect(history.progressCalls, 2);
  });

  test('solo mantiene un descanso activo por sesión', () async {
    await container.read(workoutProvider.future);
    final controller = container.read(workoutProvider.notifier);

    await controller.startFreestyle();
    await controller.addExercise(
      const Exercise(
        id: 'e1',
        name: 'Press de banca',
        muscleGroup: MuscleGroup.pecho,
        isCustom: false,
        isActive: true,
      ),
    );
    await controller.addSet('e1');

    await controller.toggleSet('e1', 1, true);
    await controller.toggleSet('e1', 2, true);

    final sets = container.read(workoutProvider).value!.exercises.single.sets;

    expect(sets.first.restEndsAtMs, isNull);
    expect(sets.last.restEndsAtMs, isNotNull);
    expect(scheduler.cancelled, contains((exerciseId: 'e1', setNumber: 1)));
    expect(scheduler.scheduled.last.setNumber, 2);
  });

  test('removeSet borra, renumera y conserva valores', () async {
    sessions.session = _sessionWithSets(const [
      ActiveSet(setNumber: 1, weightKg: 60, reps: 10),
      ActiveSet(setNumber: 2, weightKg: 65, reps: 8),
      ActiveSet(setNumber: 3, weightKg: 70, reps: 6),
    ]);
    await container.read(workoutProvider.future);

    await container.read(workoutProvider.notifier).removeSet('e1', 'set-2');

    final sets = container.read(workoutProvider).value!.exercises.single.sets;
    expect(sets.map((set) => set.setNumber), [1, 2]);
    expect(sets.map((set) => set.weightKg), [60, 70]);
    expect(sets.map((set) => set.reps), [10, 6]);
  });

  test('si se borra una serie anterior, el descanso se reprograma con el número nuevo', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    sessions.session = _sessionWithSets([
      const ActiveSet(setNumber: 1),
      const ActiveSet(setNumber: 2),
      ActiveSet(
        setNumber: 3,
        weightKg: 70,
        reps: 6,
        completed: true,
        completedAtMs: now,
        restEndsAtMs: now + 60000,
      ),
    ]);
    await container.read(workoutProvider.future);

    await container.read(workoutProvider.notifier).removeSet('e1', 'set-1');

    final sets = container.read(workoutProvider).value!.exercises.single.sets;
    expect(sets.last.setNumber, 2);
    expect(sets.last.restEndsAtMs, isNotNull);
    expect(scheduler.cancelled, contains((exerciseId: 'e1', setNumber: 3)));
    expect(scheduler.scheduled.single.setNumber, 2);
    expect(scheduler.alertsScheduled.single.setNumber, 2);
  });

  test(
    'si se borra la serie que descansa, se cancela su notificación',
    () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      sessions.session = _sessionWithSets([
        ActiveSet(
          setNumber: 1,
          completed: true,
          completedAtMs: now,
          restEndsAtMs: now + 60000,
        ),
        const ActiveSet(setNumber: 2),
      ]);
      await container.read(workoutProvider.future);

      await container.read(workoutProvider.notifier).removeSet('e1', 'set-1');

      expect(scheduler.cancelled, contains((exerciseId: 'e1', setNumber: 1)));
      expect(scheduler.scheduled, isEmpty);
      expect(scheduler.alertsScheduled, isEmpty);
    },
  );

  test('un descanso vencido no se reprograma al renumerar', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    sessions.session = _sessionWithSets([
      const ActiveSet(setNumber: 1),
      ActiveSet(
        setNumber: 2,
        completed: true,
        completedAtMs: now - 120000,
        restEndsAtMs: now - 30000,
      ),
    ]);
    await container.read(workoutProvider.future);

    await container.read(workoutProvider.notifier).removeSet('e1', 'set-1');

    expect(scheduler.scheduled, isEmpty);
    expect(scheduler.alertsScheduled, isEmpty);
  });

  test(
    'removeSet no reprograma un descanso que otra acción reemplazó',
    () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      final gatedScheduler = _GatedCancelScheduler();
      final gatedSessions = FakeActiveSessionRepository()
        ..session = _sessionWithSets([
          const ActiveSet(setNumber: 1),
          const ActiveSet(setNumber: 2),
          ActiveSet(
            setNumber: 3,
            completed: true,
            completedAtMs: now,
            restEndsAtMs: now + 60000,
          ),
        ]);
      final gatedAuth = FakeAuthRepository(initialUserId: 'user-1');
      final gated = ProviderContainer(
        overrides: [
          activeSessionRepositoryProvider.overrideWithValue(gatedSessions),
          notificationSchedulerProvider.overrideWithValue(gatedScheduler),
          authRepositoryProvider.overrideWithValue(gatedAuth),
        ],
      );
      addTearDown(gated.dispose);
      addTearDown(gatedAuth.dispose);
      await gated.read(workoutProvider.future);
      final controller = gated.read(workoutProvider.notifier);

      final remove = controller.removeSet('e1', 'set-1');
      await gatedScheduler.cancelStarted.future;

      await controller.toggleSet('e1', 1, true);

      gatedScheduler.release.complete();
      await remove;

      final sets = gated.read(workoutProvider).value!.exercises.single.sets;
      expect(sets.last.restEndsAtMs, isNull);
      expect(
        gatedScheduler.scheduled.map((item) => item.setNumber),
        contains(1),
      );
      expect(
        gatedScheduler.scheduled.where((item) => item.setNumber == 2),
        isEmpty,
      );
    },
  );

  test('reorderExercises mueve hacia abajo y renumera sortOrder', () async {
    sessions.session = _orderedSession();
    await container.read(workoutProvider.future);
    final savesBefore = sessions.saveCount;

    await container.read(workoutProvider.notifier).reorderExercises(0, 2);

    final exercises = container.read(workoutProvider).value!.exercises;
    expect(exercises.map((e) => e.exerciseId), ['e2', 'e3', 'e1']);
    expect(exercises.map((e) => e.sortOrder), [1, 2, 3]);
    expect(sessions.session!.exercises.map((e) => e.exerciseId), [
      'e2',
      'e3',
      'e1',
    ]);
    expect(sessions.saveCount, savesBefore + 1);
  });

  test('reorderExercises mueve hacia arriba', () async {
    sessions.session = _orderedSession();
    await container.read(workoutProvider.future);

    await container.read(workoutProvider.notifier).reorderExercises(2, 0);

    final exercises = container.read(workoutProvider).value!.exercises;
    expect(exercises.map((e) => e.exerciseId), ['e3', 'e1', 'e2']);
    expect(exercises.map((e) => e.sortOrder), [1, 2, 3]);
  });

  test('reorderExercises ignora índices inválidos y el mismo índice', () async {
    sessions.session = _orderedSession();
    await container.read(workoutProvider.future);
    final savesBefore = sessions.saveCount;

    final controller = container.read(workoutProvider.notifier);
    await controller.reorderExercises(0, 0);
    await controller.reorderExercises(-1, 2);
    await controller.reorderExercises(0, 99);

    expect(sessions.saveCount, savesBefore);
  });

  test('removeExercise elimina, renumera y cancela sus avisos', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    sessions.session = ActiveSession(
      clientSessionId: 'session-remove-exercise',
      title: 'Libre',
      userId: 'user-1',
      startedAtMs: 1000,
      exercises: [
        const ActiveExercise(
          exerciseId: 'e1',
          name: 'Press',
          sortOrder: 1,
          sets: [ActiveSet(setNumber: 1)],
        ),
        ActiveExercise(
          exerciseId: 'e2',
          name: 'Sentadilla',
          sortOrder: 2,
          sets: [
            ActiveSet(
              setNumber: 1,
              completed: true,
              completedAtMs: now,
              restEndsAtMs: now + 60000,
            ),
            const ActiveSet(setNumber: 2),
          ],
        ),
        const ActiveExercise(
          exerciseId: 'e3',
          name: 'Peso muerto',
          sortOrder: 3,
          sets: [ActiveSet(setNumber: 1)],
        ),
      ],
    );
    await container.read(workoutProvider.future);

    final removed = await container
        .read(workoutProvider.notifier)
        .removeExercise('e2');

    expect(removed, isTrue);
    final exercises = container.read(workoutProvider).value!.exercises;
    expect(exercises.map((e) => e.exerciseId), ['e1', 'e3']);
    expect(exercises.map((e) => e.sortOrder), [1, 2]);
    expect(
      scheduler.cancelled,
      containsAll([
        (exerciseId: 'e2', setNumber: 1),
        (exerciseId: 'e2', setNumber: 2),
      ]),
    );
  });

  test(
    'replaceExercise conserva las series y reprograma el descanso',
    () async {
      final now = DateTime.now().millisecondsSinceEpoch;
      sessions.session = ActiveSession(
        clientSessionId: 'session-replace',
        title: 'Libre',
        userId: 'user-1',
        startedAtMs: 1000,
        exercises: [
          ActiveExercise(
            exerciseId: 'e1',
            name: 'Press',
            sortOrder: 1,
            sets: [
              ActiveSet(
                setNumber: 1,
                weightKg: 60,
                reps: 10,
                completed: true,
                completedAtMs: now,
                restEndsAtMs: now + 60000,
              ),
              const ActiveSet(setNumber: 2, weightKg: 65, reps: 8),
            ],
          ),
        ],
      );
      await container.read(workoutProvider.future);

      final replaced = await container
          .read(workoutProvider.notifier)
          .replaceExercise(
            'e1',
            const Exercise(
              id: 'e9',
              name: 'Press inclinado',
              muscleGroup: MuscleGroup.pecho,
              isCustom: false,
              isActive: true,
            ),
          );

      expect(replaced, isTrue);
      final exercise = container.read(workoutProvider).value!.exercises.single;
      expect(exercise.exerciseId, 'e9');
      expect(exercise.name, 'Press inclinado');
      expect(exercise.sets, hasLength(2));
      expect(exercise.sets.first.weightKg, 60);
      expect(exercise.sets.first.completed, isTrue);
      expect(exercise.sets.first.restEndsAtMs, now + 60000);
      expect(scheduler.cancelled, contains((exerciseId: 'e1', setNumber: 1)));
      expect(scheduler.scheduled.single.exerciseId, 'e9');
      expect(scheduler.scheduled.single.setNumber, 1);
      expect(scheduler.alertsScheduled.single.exerciseId, 'e9');
    },
  );

  test(
    'replaceExercise rechaza un ejercicio que ya está en la sesión',
    () async {
      sessions.session = _orderedSession();
      await container.read(workoutProvider.future);
      final savesBefore = sessions.saveCount;

      final replaced = await container
          .read(workoutProvider.notifier)
          .replaceExercise(
            'e1',
            const Exercise(
              id: 'e2',
              name: 'Sentadilla',
              muscleGroup: MuscleGroup.cuadriceps,
              isCustom: false,
              isActive: true,
            ),
          );

      expect(replaced, isFalse);
      expect(sessions.saveCount, savesBefore);
    },
  );

  test('removeSet no deja un ejercicio sin series', () async {
    sessions.session = _sessionWithSets(const [ActiveSet(setNumber: 1)]);
    await container.read(workoutProvider.future);
    final savesBefore = sessions.saveCount;

    await container.read(workoutProvider.notifier).removeSet('e1', 'set-1');

    expect(
      container.read(workoutProvider).value!.exercises.single.sets,
      hasLength(1),
    );
    expect(sessions.saveCount, savesBefore);
  });

  test('inicia desde una plantilla y copia la estructura', () async {
    await container.read(workoutProvider.future);
    final controller = container.read(workoutProvider.notifier);

    await controller.startFromTemplate(
      RoutineTemplate(
        id: 'template-1',
        title: 'Rutina de prueba',
        updatedAt: DateTime(2026),
        exercises: const [
          RoutineExercise(
            exerciseId: 'e1',
            exerciseName: 'Press de banca',
            sortOrder: 1,
            sets: [
              RoutineTargetSet(
                setNumber: 1,
                targetWeightKg: 60,
                targetReps: 10,
                targetRir: 2,
                restSeconds: 90,
              ),
            ],
          ),
        ],
      ),
    );

    final session = container.read(workoutProvider).value!;
    expect(session.title, 'Rutina de prueba');
    expect(session.routineId, 'template-1');
    expect(session.exercises.single.sets.single.weightKg, 60);
    expect(session.exercises.single.sets.single.reps, 10);
  });

  test('al completar copia peso, reps y RIR al siguiente set vacío', () async {
    sessions.session = const ActiveSession(
      clientSessionId: 'session-copy',
      title: 'Entrenamiento libre',
      userId: 'user-1',
      startedAtMs: 1000,
      exercises: [
        ActiveExercise(
          exerciseId: 'e1',
          name: 'Press de banca',
          sortOrder: 1,
          sets: [
            ActiveSet(setNumber: 1, weightKg: 45, reps: 8, rir: 2),
            ActiveSet(setNumber: 2),
          ],
        ),
      ],
    );
    await container.read(workoutProvider.future);
    final controller = container.read(workoutProvider.notifier);

    await controller.toggleSet('e1', 1, true);

    final sets = container.read(workoutProvider).value!.exercises.single.sets;
    expect(sets.first.completed, isTrue);
    expect(sets.last.completed, isFalse);
    expect(sets.last.weightKg, 45);
    expect(sets.last.reps, 8);
    expect(sets.last.rir, 2);
  });

  test('no sobrescribe los valores planificados del siguiente set', () async {
    sessions.session = const ActiveSession(
      clientSessionId: 'session-planned',
      title: 'Entrenamiento libre',
      userId: 'user-1',
      startedAtMs: 1000,
      exercises: [
        ActiveExercise(
          exerciseId: 'e1',
          name: 'Press de banca',
          sortOrder: 1,
          sets: [
            ActiveSet(setNumber: 1, weightKg: 45, reps: 8, rir: 2),
            ActiveSet(setNumber: 2, weightKg: 50, reps: 6, rir: 1),
          ],
        ),
      ],
    );
    await container.read(workoutProvider.future);
    final controller = container.read(workoutProvider.notifier);

    await controller.toggleSet('e1', 1, true);

    final next = container
        .read(workoutProvider)
        .value!
        .exercises
        .single
        .sets
        .last;
    expect(next.weightKg, 50);
    expect(next.reps, 6);
    expect(next.rir, 1);
  });

  test('finaliza, limpia la sesión y notifica al repositorio', () async {
    await container.read(workoutProvider.future);
    final controller = container.read(workoutProvider.notifier);

    await controller.startFreestyle();
    await controller.addExercise(
      const Exercise(
        id: 'e1',
        name: 'Press de banca',
        muscleGroup: MuscleGroup.pecho,
        isCustom: false,
        isActive: true,
      ),
    );
    final set = container
        .read(workoutProvider)
        .value!
        .exercises
        .single
        .sets
        .single;
    await controller.updateSet('e1', 1, set.copyWith(reps: 10));
    await controller.toggleSet('e1', 1, true);

    final result = await controller.finish(choice: FinishChoice.saveValues);

    expect(result.isOk, isTrue);
    expect(finish.lastRequest, isNotNull);
    expect(finish.lastRequest!.logs, hasLength(1));
    expect(container.read(workoutProvider).value, isNull);
    expect(sessions.session, isNull);
    expect(scheduler.cancelAllCalled, isTrue);
  });
}

Exercise _exercise() {
  return const Exercise(
    id: 'e1',
    name: 'Press de banca',
    muscleGroup: MuscleGroup.pecho,
    isCustom: false,
    isActive: true,
  );
}

class _SaveFailingRepository extends FakeActiveSessionRepository {
  @override
  Future<void> save(ActiveSession session) async {
    throw StateError('No se pudo escribir la sesión.');
  }
}

class _GatedCancelScheduler extends FakeNotificationScheduler {
  final Completer<void> cancelStarted = Completer<void>();
  final Completer<void> release = Completer<void>();
  bool _gated = false;

  @override
  Future<void> cancelRestTimer({
    required String sessionId,
    required String exerciseId,
    required int setNumber,
  }) async {
    cancelled.add((exerciseId: exerciseId, setNumber: setNumber));
    if (!_gated) {
      _gated = true;
      cancelStarted.complete();
      await release.future;
    }
  }
}

ActiveSession _orderedSession() {
  return ActiveSession(
    clientSessionId: 'session-order',
    title: 'Libre',
    userId: 'user-1',
    startedAtMs: 1000,
    exercises: [
      ActiveExercise(
        exerciseId: 'e1',
        name: 'Press',
        sortOrder: 1,
        sets: [const ActiveSet(setNumber: 1, clientSetId: 's1-e1')],
      ),
      ActiveExercise(
        exerciseId: 'e2',
        name: 'Sentadilla',
        sortOrder: 2,
        sets: [const ActiveSet(setNumber: 1, clientSetId: 's1-e2')],
      ),
      ActiveExercise(
        exerciseId: 'e3',
        name: 'Peso muerto',
        sortOrder: 3,
        sets: [const ActiveSet(setNumber: 1, clientSetId: 's1-e3')],
      ),
    ],
  );
}

ActiveSession _sessionWithSets(List<ActiveSet> sets) {
  return ActiveSession(
    clientSessionId: 'session-remove',
    title: 'Libre',
    userId: 'user-1',
    startedAtMs: 1000,
    exercises: [
      ActiveExercise(
        exerciseId: 'e1',
        name: 'Press',
        sortOrder: 1,
        sets: [
          for (final set in sets)
            set.clientSetId == null
                ? set.copyWith(clientSetId: 'set-${set.setNumber}')
                : set,
        ],
      ),
    ],
  );
}
