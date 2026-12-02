import '../domain/progress_models.dart';

/// Builds the trained-exercise list and the session comparison from Supabase
/// rows. Kept pure so the aggregation rules are unit-testable.
abstract final class ProgressMapper {
  static List<TrainedExerciseSummary> trainedFromSessions(
    List<Map<String, dynamic>> rows,
  ) {
    final ordered = [...rows]
      ..sort((a, b) {
        return _date(b['start_time']).compareTo(_date(a['start_time']));
      });

    final history = <String, _ExerciseHistory>{};

    for (final row in ordered) {
      final date = _date(row['start_time']);
      final rawLogs = row['workout_logs'];
      if (rawLogs is! List || rawLogs.isEmpty) {
        continue;
      }

      final perExercise = <String, _SessionBest>{};
      for (final raw in rawLogs) {
        if (raw is! Map) {
          continue;
        }
        final log = Map<String, dynamic>.from(raw);
        final exerciseId = log['exercise_id'] as String?;
        if (exerciseId == null || exerciseId.isEmpty) {
          continue;
        }

        final weight = (log['weight_kg'] as num?)?.toDouble() ?? 0;
        final reps = (log['reps_completed'] as num?)?.toInt() ?? 0;
        final exercise = log['exercises'];
        final name = exercise is Map
            ? exercise['name'] as String? ?? 'Ejercicio'
            : 'Ejercicio';
        final muscle = exercise is Map
            ? exercise['muscle_group'] as String? ?? ''
            : '';

        final best = perExercise[exerciseId];
        if (best == null) {
          perExercise[exerciseId] = _SessionBest(
            date: date,
            name: name,
            muscleGroup: muscle,
            bestWeightKg: weight,
            bestWeightReps: reps,
            bestReps: reps,
            bestRepsWeightKg: weight,
          );
          continue;
        }

        if (weight > best.bestWeightKg ||
            (weight == best.bestWeightKg && reps > best.bestWeightReps)) {
          best.bestWeightKg = weight;
          best.bestWeightReps = reps;
        }
        if (reps > best.bestReps ||
            (reps == best.bestReps && weight > best.bestRepsWeightKg)) {
          best.bestReps = reps;
          best.bestRepsWeightKg = weight;
        }
      }

      for (final entry in perExercise.entries) {
        final current = history.putIfAbsent(
          entry.key,
          () => _ExerciseHistory(),
        );
        current.latest ??= entry.value;
        if (current.latest != null && current.previous == null) {
          final candidate = entry.value;
          if (!identical(current.latest, candidate)) {
            current.previous = candidate;
          }
        }
      }
    }

    final summaries = <TrainedExerciseSummary>[];
    for (final entry in history.entries) {
      final latest = entry.value.latest;
      if (latest == null) {
        continue;
      }
      final previous = entry.value.previous;
      summaries.add(
        TrainedExerciseSummary(
          exerciseId: entry.key,
          name: latest.name,
          muscleGroup: latest.muscleGroup,
          lastTrainedAt: latest.date,
          bestWeightKg: latest.bestWeightKg,
          bestWeightReps: latest.bestWeightReps,
          bestReps: latest.bestReps,
          bestRepsWeightKg: latest.bestRepsWeightKg,
          deltaWeightKg: previous == null
              ? null
              : latest.bestWeightKg - previous.bestWeightKg,
          deltaReps: previous == null
              ? null
              : latest.bestReps - previous.bestReps,
        ),
      );
    }

    summaries.sort((a, b) => b.lastTrainedAt.compareTo(a.lastTrainedAt));
    return summaries;
  }

  static Map<String, ComparisonValues> comparisonFromRpc(
    List<Map<String, dynamic>> rows,
  ) {
    final result = <String, ComparisonValues>{};
    for (final row in rows) {
      final exerciseId = row['exercise_id'] as String?;
      final setNumber = (row['set_number'] as num?)?.toInt();
      if (exerciseId == null || exerciseId.isEmpty || setNumber == null) {
        continue;
      }

      final previousWeight = (row['previous_weight_kg'] as num?)?.toDouble();
      final previousReps = (row['previous_reps'] as num?)?.toInt();
      if (previousWeight == null && previousReps == null) {
        continue;
      }

      result[SessionComparison.keyFor(
        exerciseId,
        setNumber,
      )] = ComparisonValues(
        previousWeightKg: previousWeight,
        previousReps: previousReps,
        previousRir: (row['previous_rir'] as num?)?.toInt(),
        previousDate: _nullableDate(row['previous_completed_at']),
      );
    }
    return result;
  }

  static DateTime _date(Object? value) {
    final parsed = _nullableDate(value);
    return parsed ?? DateTime.fromMillisecondsSinceEpoch(0);
  }

  static DateTime? _nullableDate(Object? value) {
    if (value is! String) {
      return null;
    }
    return DateTime.tryParse(value)?.toLocal();
  }
}

class _ExerciseHistory {
  _SessionBest? latest;
  _SessionBest? previous;
}

class _SessionBest {
  _SessionBest({
    required this.date,
    required this.name,
    required this.muscleGroup,
    required this.bestWeightKg,
    required this.bestWeightReps,
    required this.bestReps,
    required this.bestRepsWeightKg,
  });

  final DateTime date;
  final String name;
  final String muscleGroup;
  double bestWeightKg;
  int bestWeightReps;
  int bestReps;
  double bestRepsWeightKg;
}
