import 'exercise_best.dart';
import 'workout_models.dart';

/// The kind of historical mark a set beats.
enum SessionPrKind { weight, reps }

/// One record set found in the session being finished.
class SessionPr {
  const SessionPr({
    required this.exerciseId,
    required this.exerciseName,
    required this.setNumber,
    required this.weightKg,
    required this.reps,
    required this.kind,
  });

  final String exerciseId;
  final String exerciseName;
  final int setNumber;
  final double weightKg;
  final int reps;
  final SessionPrKind kind;
}

/// Finds records independently from the improvement shown in the summary.
///
/// [SessionImprovementsCalculator] keeps a single best improvement per
/// exercise, which can hide a record achieved by another set (for example a
/// brand-new set that was not compared against a ghost). This calculator scans
/// every completed set, so the summary can badge any historical mark:
///
/// - weight record: the set weighs more than the historical maximum;
/// - reps record: it uses the historical maximum weight for more reps than
///   any previous set at that weight.
///
/// It keeps the strongest record per exercise (higher weight, then more reps,
/// then the lowest set number) so the summary stays short.
abstract final class SessionPrsCalculator {
  static List<SessionPr> calculate({
    required ActiveSession session,
    required Map<String, ExerciseBest> bests,
  }) {
    if (bests.isEmpty) {
      return const [];
    }

    final records = <SessionPr>[];
    for (final exercise in session.exercises) {
      final best = bests[exercise.exerciseId];
      if (best == null) {
        continue;
      }

      SessionPr? strongest;
      for (final set in exercise.sets) {
        final weightKg = set.weightKg;
        final reps = set.reps;
        if (!set.completed || weightKg == null || reps == null || reps <= 0) {
          continue;
        }

        final isWeightPr = weightKg > best.maxWeightKg;
        final isRepsPr =
            weightKg == best.maxWeightKg && reps > best.repsAtMaxWeight;
        if (!isWeightPr && !isRepsPr) {
          continue;
        }

        final candidate = SessionPr(
          exerciseId: exercise.exerciseId,
          exerciseName: exercise.name,
          setNumber: set.setNumber,
          weightKg: weightKg,
          reps: reps,
          kind: isWeightPr ? SessionPrKind.weight : SessionPrKind.reps,
        );
        if (strongest == null || _compare(candidate, strongest) < 0) {
          strongest = candidate;
        }
      }

      if (strongest != null) {
        records.add(strongest);
      }
    }

    return List.unmodifiable(records);
  }

  static int _compare(SessionPr a, SessionPr b) {
    final weight = b.weightKg.compareTo(a.weightKg);
    if (weight != 0) {
      return weight;
    }
    final reps = b.reps.compareTo(a.reps);
    if (reps != 0) {
      return reps;
    }
    return a.setNumber.compareTo(b.setNumber);
  }
}
