import 'workout_models.dart';

class NextWorkoutSet {
  const NextWorkoutSet({required this.exercise, required this.set});

  final ActiveExercise exercise;
  final ActiveSet set;
}

class ActiveRest {
  const ActiveRest({required this.exercise, required this.set});

  final ActiveExercise exercise;
  final ActiveSet set;
}

class RestRef {
  const RestRef({required this.exerciseId, required this.setNumber});

  final String exerciseId;
  final int setNumber;
}

class CompleteSetResult {
  const CompleteSetResult({
    required this.session,
    required this.restEndsAtMs,
    required this.previousRests,
  });

  final ActiveSession session;
  final int restEndsAtMs;
  final List<RestRef> previousRests;
}

/// First set that has not been completed, in exercise/set order.
NextWorkoutSet? nextWorkoutSet(ActiveSession session) {
  final exercises = [...session.exercises]
    ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

  for (final exercise in exercises) {
    final sets = [...exercise.sets]
      ..sort((a, b) => a.setNumber.compareTo(b.setNumber));
    for (final set in sets) {
      if (!set.completed) {
        return NextWorkoutSet(exercise: exercise, set: set);
      }
    }
  }

  return null;
}

/// The checkbox in the workout table only enables sets with repetitions.
bool canCompleteFromNotification(ActiveSet set) {
  return (set.reps ?? 0) > 0;
}

/// The most recently started rest that has not finished yet.
ActiveRest? activeRestAt(ActiveSession session, int nowMs) {
  ActiveRest? best;
  var bestScore = -1;

  for (final exercise in session.exercises) {
    for (final set in exercise.sets) {
      final endsAt = set.restEndsAtMs;
      if (endsAt == null || endsAt <= nowMs) {
        continue;
      }

      final score = set.completedAtMs ?? endsAt;
      if (score >= bestScore) {
        bestScore = score;
        best = ActiveRest(exercise: exercise, set: set);
      }
    }
  }

  return best;
}

/// Marks a set as completed and starts its rest.
///
/// Mirrors the UI rule: a new completion clears any other active rest. The
/// returned [CompleteSetResult.previousRests] lists the rests the caller must
/// cancel. Returns null when the exercise/set does not exist.
CompleteSetResult? completeWorkoutSet({
  required ActiveSession session,
  required String exerciseId,
  required int setNumber,
  required int nowMs,
}) {
  final exercises = <ActiveExercise>[];
  final previousRests = <RestRef>[];
  int? restEndsAtMs;
  var found = false;

  for (final exercise in session.exercises) {
    final isTargetExercise = exercise.exerciseId == exerciseId;
    final sets = <ActiveSet>[];
    int? targetIndex;

    for (var index = 0; index < exercise.sets.length; index++) {
      final set = exercise.sets[index];
      final isTarget = isTargetExercise && set.setNumber == setNumber;

      if (isTarget) {
        found = true;
        targetIndex = index;
        restEndsAtMs = nowMs + set.restSeconds * 1000;
        sets.add(
          set.copyWith(
            completed: true,
            completedAtMs: nowMs,
            restEndsAtMs: restEndsAtMs,
          ),
        );
        continue;
      }

      if (set.restEndsAtMs != null) {
        previousRests.add(
          RestRef(exerciseId: exercise.exerciseId, setNumber: set.setNumber),
        );
        sets.add(set.copyWith(restEndsAtMs: null));
      } else {
        sets.add(set);
      }
    }

    // Auto-advance: the next set inherits values only when it has no planned
    // targets of its own.
    if (isTargetExercise &&
        targetIndex != null &&
        targetIndex + 1 < sets.length) {
      final next = sets[targetIndex + 1];
      if (next.weightKg == null && next.reps == null) {
        final source = sets[targetIndex];
        sets[targetIndex + 1] = next.copyWith(
          weightKg: source.weightKg,
          reps: source.reps,
          rir: source.rir,
        );
      }
    }

    exercises.add(exercise.copyWith(sets: sets));
  }

  if (!found) {
    return null;
  }

  return CompleteSetResult(
    session: session.copyWith(exercises: exercises, updatedAtMs: nowMs),
    restEndsAtMs: restEndsAtMs!,
    previousRests: previousRests,
  );
}
