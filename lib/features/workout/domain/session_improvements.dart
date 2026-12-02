import '../../../core/domain/improvement_rules.dart';
import 'exercise_best.dart';
import 'workout_models.dart';

class SessionImprovement {
  const SessionImprovement({
    required this.exerciseId,
    required this.exerciseName,
    required this.setNumber,
    required this.previousWeightKg,
    required this.previousReps,
    required this.weightKg,
    required this.reps,
    required this.isPr,
  });

  final String exerciseId;
  final String exerciseName;
  final int setNumber;
  final double previousWeightKg;
  final int previousReps;
  final double weightKg;
  final int reps;
  final bool isPr;

  double get deltaWeightKg => weightKg - previousWeightKg;

  int get deltaReps => reps - previousReps;
}

abstract final class SessionImprovementsCalculator {
  static List<SessionImprovement> calculate({
    required ActiveSession session,
    required Map<String, List<GhostSet>> ghosts,
    Map<String, ExerciseBest> bests = const {},
  }) {
    final improvements = <SessionImprovement>[];

    for (final exercise in session.exercises) {
      final ghostSets = ghosts[exercise.exerciseId];
      if (ghostSets == null || ghostSets.isEmpty) {
        continue;
      }

      final ghostBySetNumber = <int, GhostSet>{};
      for (final ghost in ghostSets) {
        ghostBySetNumber.putIfAbsent(ghost.setNumber, () => ghost);
      }

      _Candidate? best;
      for (final set in exercise.sets) {
        final weightKg = set.weightKg;
        final reps = set.reps;
        if (!set.completed || weightKg == null || reps == null) {
          continue;
        }

        final previous = ghostBySetNumber[set.setNumber];
        if (previous == null) {
          continue;
        }

        if (!ImprovementRules.isImprovement(
          previousWeightKg: previous.weightKg,
          previousReps: previous.reps,
          weightKg: weightKg,
          reps: reps,
        )) {
          continue;
        }

        final candidate = _Candidate(previous: previous, current: set);
        if (best == null || _compareCandidates(candidate, best) < 0) {
          best = candidate;
        }
      }

      if (best == null) {
        continue;
      }

      final historical = bests[exercise.exerciseId];
      improvements.add(
        SessionImprovement(
          exerciseId: exercise.exerciseId,
          exerciseName: exercise.name,
          setNumber: best.setNumber,
          previousWeightKg: best.previous.weightKg,
          previousReps: best.previous.reps,
          weightKg: best.weightKg,
          reps: best.reps,
          isPr: historical != null && _isPr(best, historical),
        ),
      );
    }

    return List.unmodifiable(improvements);
  }

  static int _compareCandidates(_Candidate a, _Candidate b) {
    final weight = b.deltaWeightKg.compareTo(a.deltaWeightKg);
    if (weight != 0) {
      return weight;
    }
    final reps = b.deltaReps.compareTo(a.deltaReps);
    if (reps != 0) {
      return reps;
    }
    return a.setNumber.compareTo(b.setNumber);
  }

  static bool _isPr(_Candidate candidate, ExerciseBest best) {
    return candidate.weightKg > best.maxWeightKg ||
        (candidate.weightKg == best.maxWeightKg &&
            candidate.reps > best.repsAtMaxWeight);
  }
}

class _Candidate {
  const _Candidate({required this.previous, required this.current});

  final GhostSet previous;
  final ActiveSet current;

  int get setNumber => current.setNumber;

  double get weightKg => current.weightKg!;

  int get reps => current.reps!;

  double get deltaWeightKg => weightKg - previous.weightKg;

  int get deltaReps => reps - previous.reps;
}
