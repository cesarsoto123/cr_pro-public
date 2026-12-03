import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/result/result.dart';
import '../../../core/services/notification_providers.dart';
import '../../auth/presentation/session_controller.dart';
import '../../exercises/domain/exercise.dart';
import '../../history/data/history_providers.dart';
import '../../routines/domain/routine_template.dart';
import '../../routines/presentation/template_list_controller.dart';
import '../data/finish_providers.dart';
import '../data/workout_providers.dart';
import '../domain/finish_models.dart';
import '../domain/workout_models.dart';
import '../domain/workout_progress.dart';

class WorkoutController extends AsyncNotifier<ActiveSession?> {
  static const Uuid _uuid = Uuid();

  bool _starting = false;
  Future<ActiveSession?>? _loadFuture;

  /// Whether a start request is currently being persisted.
  ///
  /// Callers such as the Entrenar module use it to avoid launching a second
  /// route while the first session is still being saved.
  bool get isStarting => _starting;

  @override
  Future<ActiveSession?> build() {
    final load = _loadWithSetIds();
    _loadFuture = load;
    return load;
  }

  Future<ActiveSession?> _loadWithSetIds() async {
    final repository = ref.read(activeSessionRepositoryProvider);
    final loaded = await repository.load();
    if (loaded == null) {
      return null;
    }

    final normalized = _withSetIds(loaded);
    if (identical(normalized, loaded)) {
      return loaded;
    }

    // Best-effort migration. A failed local write must not hide a valid
    // session, and a concurrent owner claim must win over this snapshot.
    try {
      final latest = await repository.load();
      if (latest == null) {
        return normalized;
      }
      if (latest.clientSessionId != loaded.clientSessionId) {
        return _withSetIds(latest);
      }
      final snapshot = latest.userId == loaded.userId
          ? normalized
          : _withSetIds(latest);
      await repository.save(snapshot);
      return snapshot;
    } catch (_) {
      return normalized;
    }
  }

  ActiveSession _withSetIds(ActiveSession session) {
    var changed = false;
    final exercises = <ActiveExercise>[];

    for (final exercise in session.exercises) {
      var exerciseChanged = false;
      final sets = <ActiveSet>[];
      for (final set in exercise.sets) {
        if (set.clientSetId == null) {
          changed = true;
          exerciseChanged = true;
          sets.add(set.copyWith(clientSetId: _uuid.v4()));
        } else {
          sets.add(set);
        }
      }
      exercises.add(exerciseChanged ? exercise.copyWith(sets: sets) : exercise);
    }

    return changed ? session.copyWith(exercises: exercises) : session;
  }

  Future<bool> startFreestyle() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    return _start(
      ActiveSession(
        clientSessionId: _uuid.v4(),
        title: 'Entrenamiento libre',
        userId: ref.read(sessionProvider).profile?.id,
        startedAtMs: now,
        exercises: const [],
      ),
    );
  }

  Future<bool> startFromTemplate(RoutineTemplate template) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final exercises = <ActiveExercise>[
      for (var i = 0; i < template.exercises.length; i++)
        ActiveExercise(
          exerciseId: template.exercises[i].exerciseId,
          name: template.exercises[i].exerciseName,
          sortOrder: i + 1,
          sets: [
            for (final set in template.exercises[i].sets)
              ActiveSet(
                setNumber: set.setNumber,
                clientSetId: _uuid.v4(),
                weightKg: set.targetWeightKg,
                reps: set.targetReps,
                rir: set.targetRir,
                restSeconds: set.restSeconds,
              ),
          ],
        ),
    ];

    return _start(
      ActiveSession(
        clientSessionId: _uuid.v4(),
        title: template.title,
        routineId: template.id,
        userId: ref.read(sessionProvider).profile?.id,
        startedAtMs: now,
        exercises: exercises,
      ),
    );
  }

  Future<bool> _start(ActiveSession session) async {
    if (_starting) {
      return false;
    }

    _starting = true;
    try {
      var active = state.value;
      if (state.isLoading && !state.hasValue) {
        active = await _loadFuture;
      }

      if (state.hasError && !state.hasValue) {
        throw state.error!;
      }

      // Never replace an open session, even if another caller raced us.
      if (active != null) {
        return false;
      }

      final scheduler = ref.read(notificationSchedulerProvider);
      await scheduler.initialize();
      final granted = await scheduler.requestPermission();
      ref.read(notificationPermissionProvider.notifier).set(granted);
      await _save(session);
      return true;
    } finally {
      _starting = false;
    }
  }

  Future<void> addExercise(Exercise exercise) async {
    final session = state.value;
    if (session == null ||
        session.exercises.any((item) => item.exerciseId == exercise.id)) {
      return;
    }

    final ghostResult = await ref
        .read(ghostRepositoryProvider)
        .fetchLastLogs(exercise.id);
    final ghosts = ghostResult is Ok<List<GhostSet>>
        ? ghostResult.value
        : const <GhostSet>[];
    final firstGhost = ghosts.isEmpty ? null : ghosts.first;

    final updated = session.copyWith(
      exercises: [
        ...session.exercises,
        ActiveExercise(
          exerciseId: exercise.id,
          name: exercise.name,
          sortOrder: session.exercises.length + 1,
          sets: [
            ActiveSet(
              setNumber: 1,
              clientSetId: _uuid.v4(),
              weightKg: firstGhost?.weightKg,
            ),
          ],
        ),
      ],
    );

    await _save(updated);
  }

  /// Removes an exercise and renumbers the remaining `sortOrder` values.
  ///
  /// Its rest notifications are cancelled, including the 3-2-1 alert and the
  /// end-of-rest bell, so deleting the exercise cannot leave a cue behind.
  Future<bool> removeExercise(String exerciseId) async {
    final session = state.value;
    if (session == null) {
      return false;
    }

    final index = session.exercises.indexWhere(
      (exercise) => exercise.exerciseId == exerciseId,
    );
    if (index == -1) {
      return false;
    }

    final removed = session.exercises[index];
    final remaining = [...session.exercises]..removeAt(index);
    await _save(
      session.copyWith(
        exercises: [
          for (var item = 0; item < remaining.length; item++)
            remaining[item].copyWith(sortOrder: item + 1),
        ],
      ),
    );

    final scheduler = ref.read(notificationSchedulerProvider);
    for (final set in removed.sets) {
      await scheduler.cancelRestTimer(
        sessionId: session.clientSessionId,
        exerciseId: exerciseId,
        setNumber: set.setNumber,
      );
    }
    return true;
  }

  /// Swaps the catalog exercise while keeping the current sets and values.
  ///
  /// This is what the user expects from "reemplazar": the structure and any
  /// typed weights stay, only the exercise identity (and its history column)
  /// changes.
  Future<bool> replaceExercise(String exerciseId, Exercise replacement) async {
    final session = state.value;
    if (session == null) {
      return false;
    }

    final index = session.exercises.indexWhere(
      (exercise) => exercise.exerciseId == exerciseId,
    );
    if (index == -1) {
      return false;
    }
    if (session.exercises.any(
      (exercise) => exercise.exerciseId == replacement.id,
    )) {
      return false;
    }

    final current = session.exercises[index];
    final exercises = [...session.exercises];
    exercises[index] = current.copyWith(
      exerciseId: replacement.id,
      name: replacement.name,
    );
    await _save(session.copyWith(exercises: exercises));

    final scheduler = ref.read(notificationSchedulerProvider);
    for (final set in current.sets) {
      await scheduler.cancelRestTimer(
        sessionId: session.clientSessionId,
        exerciseId: exerciseId,
        setNumber: set.setNumber,
      );
    }

    final latest = state.value;
    if (latest == null) {
      return true;
    }
    final rest = activeRestAt(latest, DateTime.now().millisecondsSinceEpoch);
    if (rest != null && rest.exercise.exerciseId == replacement.id) {
      await _scheduleRestNotifications(
        session: latest,
        exerciseId: replacement.id,
        exerciseName: replacement.name,
        setNumber: rest.set.setNumber,
        endsAtMs: rest.set.restEndsAtMs!,
      );
    }
    return true;
  }

  Future<void> addSet(String exerciseId) async {
    final session = state.value;
    if (session == null) {
      return;
    }

    final exercises = [...session.exercises];
    final index = exercises.indexWhere(
      (exercise) => exercise.exerciseId == exerciseId,
    );
    if (index == -1) {
      return;
    }

    final exercise = exercises[index];
    final lastSet = exercise.sets.isEmpty ? null : exercise.sets.last;
    final sets = [
      ...exercise.sets,
      ActiveSet(
        setNumber: exercise.sets.length + 1,
        clientSetId: _uuid.v4(),
        weightKg: lastSet?.weightKg,
        reps: lastSet?.reps,
        rir: lastSet?.rir,
        restSeconds: lastSet?.restSeconds ?? 90,
      ),
    ];
    exercises[index] = exercise.copyWith(sets: sets);

    await _save(session.copyWith(exercises: exercises));
  }

  /// Deletes a set, renumbers the rest and keeps rest notifications coherent.
  ///
  /// An exercise must keep at least one set: the finish RPC rejects an exercise
  /// with an empty set list when the template is updated.
  Future<bool> removeSet(String exerciseId, String clientSetId) async {
    final session = state.value;
    if (session == null) {
      return false;
    }

    final exercises = [...session.exercises];
    final exerciseIndex = exercises.indexWhere(
      (exercise) => exercise.exerciseId == exerciseId,
    );
    if (exerciseIndex == -1) {
      return false;
    }

    final exercise = exercises[exerciseIndex];
    final sets = [...exercise.sets];
    if (sets.length <= 1) {
      return false;
    }

    final targetIndex = sets.indexWhere(
      (set) => set.clientSetId == clientSetId,
    );
    if (targetIndex == -1) {
      return false;
    }

    final target = sets[targetIndex];
    sets.removeAt(targetIndex);
    final now = DateTime.now().millisecondsSinceEpoch;

    final renumbered = <ActiveSet>[];
    final movedRests =
        <({int oldNumber, int newNumber, int endsAtMs, String? clientSetId})>[];
    for (var index = 0; index < sets.length; index++) {
      final set = sets[index];
      final newNumber = index + 1;
      final endsAt = set.restEndsAtMs;
      renumbered.add(
        set.setNumber == newNumber ? set : set.copyWith(setNumber: newNumber),
      );
      if (endsAt != null && endsAt > now && set.setNumber != newNumber) {
        movedRests.add((
          oldNumber: set.setNumber,
          newNumber: newNumber,
          endsAtMs: endsAt,
          clientSetId: set.clientSetId,
        ));
      }
    }

    exercises[exerciseIndex] = exercise.copyWith(sets: renumbered);
    await _save(session.copyWith(exercises: exercises));

    // Reconcile notifications against the latest state: a concurrent
    // completion may have replaced the moved rest while the save was in flight.
    final latest = state.value;
    if (latest == null) {
      return true;
    }
    ActiveExercise? latestExercise;
    for (final item in latest.exercises) {
      if (item.exerciseId == exerciseId) {
        latestExercise = item;
        break;
      }
    }
    if (latestExercise == null) {
      return true;
    }

    final scheduler = ref.read(notificationSchedulerProvider);
    if (target.restEndsAtMs != null) {
      final occupant = _setAt(latestExercise, target.setNumber);
      final occupiedByOtherRest =
          occupant != null &&
          occupant.clientSetId != target.clientSetId &&
          occupant.restEndsAtMs != null;
      if (!occupiedByOtherRest) {
        await scheduler.cancelRestTimer(
          sessionId: session.clientSessionId,
          exerciseId: exerciseId,
          setNumber: target.setNumber,
        );
      }
    }

    for (final moved in movedRests) {
      final movedId = moved.clientSetId;
      if (movedId == null) {
        continue;
      }

      ActiveSet? current;
      for (final set in latestExercise.sets) {
        if (set.clientSetId == movedId) {
          current = set;
          break;
        }
      }
      if (current == null ||
          current.setNumber != moved.newNumber ||
          current.restEndsAtMs != moved.endsAtMs) {
        continue;
      }

      final oldOccupant = _setAt(latestExercise, moved.oldNumber);
      final oldOccupiedByOtherRest =
          oldOccupant != null &&
          oldOccupant.clientSetId != movedId &&
          oldOccupant.restEndsAtMs != null;
      if (!oldOccupiedByOtherRest) {
        await scheduler.cancelRestTimer(
          sessionId: session.clientSessionId,
          exerciseId: exerciseId,
          setNumber: moved.oldNumber,
        );
      }

      // The cancel above may have awaited while another mutation replaced the
      // rest; schedule only if the same set still owns it.
      final currentNow = _findSet(state.value, exerciseId, movedId);
      if (currentNow == null ||
          currentNow.setNumber != moved.newNumber ||
          currentNow.restEndsAtMs != moved.endsAtMs) {
        continue;
      }
      await _scheduleRestNotifications(
        session: session,
        exerciseId: exerciseId,
        exerciseName: exercise.name,
        setNumber: moved.newNumber,
        endsAtMs: moved.endsAtMs,
      );
    }

    return true;
  }

  ActiveSet? _setAt(ActiveExercise exercise, int setNumber) {
    for (final set in exercise.sets) {
      if (set.setNumber == setNumber) {
        return set;
      }
    }
    return null;
  }

  ActiveSet? _findSet(
    ActiveSession? session,
    String exerciseId,
    String clientSetId,
  ) {
    if (session == null) {
      return null;
    }
    for (final exercise in session.exercises) {
      if (exercise.exerciseId != exerciseId) {
        continue;
      }
      for (final set in exercise.sets) {
        if (set.clientSetId == clientSetId) {
          return set;
        }
      }
    }
    return null;
  }

  /// Moves an exercise and renumbers `sortOrder` 1..n.
  ///
  /// [newIndex] is the final index reported by `ReorderableListView.onReorderItem`.
  Future<void> reorderExercises(int oldIndex, int newIndex) async {
    final session = state.value;
    if (session == null) {
      return;
    }

    final items = [...session.exercises];
    if (oldIndex < 0 || oldIndex >= items.length) {
      return;
    }
    if (newIndex < 0 || newIndex >= items.length || newIndex == oldIndex) {
      return;
    }

    final item = items.removeAt(oldIndex);
    items.insert(newIndex, item);
    await _save(
      session.copyWith(
        exercises: [
          for (var index = 0; index < items.length; index++)
            items[index].copyWith(sortOrder: index + 1),
        ],
      ),
    );
  }

  Future<void> updateSet(
    String exerciseId,
    int setNumber,
    ActiveSet updated,
  ) async {
    final session = state.value;
    if (session == null) {
      return;
    }

    final exercises = [...session.exercises];
    final exerciseIndex = exercises.indexWhere(
      (exercise) => exercise.exerciseId == exerciseId,
    );
    if (exerciseIndex == -1) {
      return;
    }

    final exercise = exercises[exerciseIndex];
    final sets = [...exercise.sets];
    final setIndex = sets.indexWhere((set) => set.setNumber == setNumber);
    if (setIndex == -1) {
      return;
    }

    // A text field can commit its last value after the set was marked (for
    // example, when focus moves to the finish button). Keep the completion and
    // rest state from the current snapshot and merge only the editable fields;
    // otherwise a delayed edit built from an older widget would uncheck the set
    // and orphan its rest notification.
    final current = sets[setIndex];
    sets[setIndex] = current.copyWith(
      weightKg: updated.weightKg,
      reps: updated.reps,
      rir: updated.rir,
    );
    exercises[exerciseIndex] = exercise.copyWith(sets: sets);

    await _save(session.copyWith(exercises: exercises));
  }

  Future<void> toggleSet(
    String exerciseId,
    int setNumber,
    bool completed,
  ) async {
    final session = state.value;
    if (session == null) {
      return;
    }

    if (completed) {
      final result = completeWorkoutSet(
        session: session,
        exerciseId: exerciseId,
        setNumber: setNumber,
        nowMs: DateTime.now().millisecondsSinceEpoch,
      );
      if (result == null) {
        return;
      }

      await _save(result.session);

      final scheduler = ref.read(notificationSchedulerProvider);
      for (final rest in result.previousRests) {
        await scheduler.cancelRestTimer(
          sessionId: session.clientSessionId,
          exerciseId: rest.exerciseId,
          setNumber: rest.setNumber,
        );
      }
      final completedExercise = session.exercises.firstWhere(
        (exercise) => exercise.exerciseId == exerciseId,
      );
      await _scheduleRestNotifications(
        session: session,
        exerciseId: exerciseId,
        exerciseName: completedExercise.name,
        setNumber: setNumber,
        endsAtMs: result.restEndsAtMs,
      );
      return;
    }

    final exercises = [...session.exercises];
    final exerciseIndex = exercises.indexWhere(
      (exercise) => exercise.exerciseId == exerciseId,
    );
    if (exerciseIndex == -1) {
      return;
    }

    final exercise = exercises[exerciseIndex];
    final sets = [...exercise.sets];
    final setIndex = sets.indexWhere((set) => set.setNumber == setNumber);
    if (setIndex == -1) {
      return;
    }

    final target = sets[setIndex];
    if (!target.completed) {
      return;
    }

    sets[setIndex] = target.copyWith(
      completed: false,
      completedAtMs: null,
      restEndsAtMs: null,
    );
    exercises[exerciseIndex] = exercise.copyWith(sets: sets);

    await _save(session.copyWith(exercises: exercises));
    await ref
        .read(notificationSchedulerProvider)
        .cancelRestTimer(
          sessionId: session.clientSessionId,
          exerciseId: exerciseId,
          setNumber: setNumber,
        );
  }

  /// Schedules both rest cues: the 3-2-1 alert and the bell at zero.
  ///
  /// They are ordinary local notifications, so they fire whether the app is
  /// open or in the background. Keeping them together guarantees that moving
  /// or adjusting a rest never leaves the 3-2-1 alert at its old time.
  Future<void> _scheduleRestNotifications({
    required ActiveSession session,
    required String exerciseId,
    required String exerciseName,
    required int setNumber,
    required int endsAtMs,
  }) async {
    final scheduler = ref.read(notificationSchedulerProvider);
    await scheduler.scheduleRestTimer(
      sessionId: session.clientSessionId,
      exerciseId: exerciseId,
      setNumber: setNumber,
      endsAtMs: endsAtMs,
    );
    await scheduler.scheduleRestCountdownAlert(
      sessionId: session.clientSessionId,
      exerciseId: exerciseId,
      setNumber: setNumber,
      endsAtMs: endsAtMs,
      body: '$exerciseName · serie $setNumber',
    );
  }

  Future<void> adjustRest(
    String exerciseId,
    int setNumber,
    int deltaSeconds,
  ) async {
    final session = state.value;
    if (session == null) {
      return;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final exercises = [...session.exercises];
    final exerciseIndex = exercises.indexWhere(
      (exercise) => exercise.exerciseId == exerciseId,
    );
    if (exerciseIndex == -1) {
      return;
    }

    final exercise = exercises[exerciseIndex];
    final sets = [...exercise.sets];
    final setIndex = sets.indexWhere((set) => set.setNumber == setNumber);
    if (setIndex == -1) {
      return;
    }

    final set = sets[setIndex];
    final currentEnd = set.restEndsAtMs == null || set.restEndsAtMs! < now
        ? now
        : set.restEndsAtMs!;
    final nextEnd = currentEnd + deltaSeconds * 1000;
    final endsAtMs = nextEnd < now ? now : nextEnd;
    sets[setIndex] = set.copyWith(restEndsAtMs: endsAtMs);
    exercises[exerciseIndex] = exercise.copyWith(sets: sets);

    final updatedSession = session.copyWith(exercises: exercises);
    await _save(updatedSession);

    if (set.completed) {
      await _scheduleRestNotifications(
        session: session,
        exerciseId: exerciseId,
        exerciseName: exercise.name,
        setNumber: setNumber,
        endsAtMs: endsAtMs,
      );
    }
  }

  /// Ends the active rest for a set without touching its completed state.
  ///
  /// The session is saved before the notification is cancelled so a concurrent
  /// `toggleSet`/`adjustRest` that runs while the cancel is in flight cannot be
  /// overwritten by a stale snapshot. Trade-off: if saving fails, the local
  /// notification may remain scheduled, but the active session is unchanged and
  /// still owns it. The workout page must only offer this for a rest whose
  /// `restEndsAtMs` is still in the future.
  Future<void> skipRest(String exerciseId, int setNumber) async {
    final session = state.value;
    if (session == null) {
      return;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final exercises = [...session.exercises];
    final exerciseIndex = exercises.indexWhere(
      (exercise) => exercise.exerciseId == exerciseId,
    );
    if (exerciseIndex == -1) {
      return;
    }

    final exercise = exercises[exerciseIndex];
    final sets = [...exercise.sets];
    final setIndex = sets.indexWhere((set) => set.setNumber == setNumber);
    if (setIndex == -1) {
      return;
    }

    final targetSet = sets[setIndex];
    if (targetSet.restEndsAtMs == null) {
      return;
    }

    sets[setIndex] = targetSet.copyWith(restEndsAtMs: now);
    exercises[exerciseIndex] = exercise.copyWith(sets: sets);

    await _save(session.copyWith(exercises: exercises));

    await ref
        .read(notificationSchedulerProvider)
        .cancelRestTimer(
          sessionId: session.clientSessionId,
          exerciseId: exerciseId,
          setNumber: setNumber,
        );
  }

  Future<Result<FinishResult>> finish({
    required FinishChoice choice,
    String? templateTitle,
    bool detachTemplate = false,
  }) async {
    final session = state.value;
    if (session == null) {
      return const Failure(UnexpectedError('No hay una sesión activa.'));
    }

    final result = await ref
        .read(finishRepositoryProvider)
        .finish(
          FinishRequest(
            session: session,
            choice: choice,
            templateTitle: templateTitle,
            detachTemplate: detachTemplate,
          ),
        );

    if (result is Ok<FinishResult>) {
      await ref
          .read(workoutRuntimeStoreProvider)
          .markClosed(session.clientSessionId);
      await ref.read(activeSessionRepositoryProvider).clear();
      await ref.read(notificationSchedulerProvider).cancelAll();
      ref.invalidate(ghostProvider);
      ref.invalidate(historyListProvider);
      ref.invalidate(trainedExercisesProvider);
      ref.invalidate(progressProvider);
      ref.invalidate(templateListProvider);
      state = const AsyncData(null);
    }

    return result;
  }

  Future<void> discard() async {
    final session = state.value;
    if (session != null) {
      await ref
          .read(workoutRuntimeStoreProvider)
          .markClosed(session.clientSessionId);
    }
    await ref.read(activeSessionRepositoryProvider).clear();
    await ref.read(notificationSchedulerProvider).cancelAll();
    state = const AsyncData(null);
  }

  Future<void> reloadFromStorage() async {
    final loaded = await ref.read(activeSessionRepositoryProvider).load();
    if (!ref.mounted) {
      return;
    }

    final current = state.value;
    if (loaded == null) {
      if (current != null) {
        state = const AsyncData(null);
      }
      return;
    }

    final currentStamp = current?.updatedAtMs ?? 0;
    final loadedStamp = loaded.updatedAtMs ?? 0;
    if (current == null ||
        loaded.clientSessionId != current.clientSessionId ||
        loadedStamp > currentStamp) {
      state = AsyncData(loaded);
    }
  }

  Future<void> _save(ActiveSession session) async {
    final stamped = session.copyWith(
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    state = AsyncData(stamped);
    await ref.read(activeSessionRepositoryProvider).save(stamped);
  }
}

final workoutProvider =
    AsyncNotifierProvider<WorkoutController, ActiveSession?>(
      WorkoutController.new,
    );
