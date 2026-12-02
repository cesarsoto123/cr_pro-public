import '../domain/history_models.dart';

abstract final class HistoryMapper {
  static WorkoutSessionSummary summaryFromMap(Map<String, dynamic> map) {
    final rawLogs = map['workout_logs'];
    var tonnage = 0.0;
    var setCount = 0;

    if (rawLogs is List) {
      setCount = rawLogs.length;
      for (final raw in rawLogs) {
        final log = Map<String, dynamic>.from(raw as Map);
        final weight = (log['weight_kg'] as num?)?.toDouble() ?? 0;
        final reps = (log['reps_completed'] as num?)?.toInt() ?? 0;
        tonnage += weight * reps;
      }
    }

    return WorkoutSessionSummary(
      id: map['id'] as String,
      title: map['session_title'] as String? ?? '',
      routineId: map['routine_id'] as String?,
      startTime: _date(map['start_time']),
      durationSeconds: (map['duration_seconds'] as num?)?.toInt() ?? 0,
      tonnageKg: tonnage,
      setCount: setCount,
    );
  }

  static WorkoutSessionDetail detailFromMap(Map<String, dynamic> map) {
    final logs = <WorkoutLogEntry>[];
    final rawLogs = map['workout_logs'];
    if (rawLogs is List) {
      for (final raw in rawLogs) {
        final log = Map<String, dynamic>.from(raw as Map);
        final exercise = log['exercises'];
        final exerciseName = exercise is Map
            ? exercise['name'] as String?
            : null;
        logs.add(
          WorkoutLogEntry(
            exerciseId: log['exercise_id'] as String? ?? '',
            exerciseName: exerciseName ?? 'Ejercicio',
            setNumber: (log['set_number'] as num?)?.toInt() ?? 0,
            weightKg: (log['weight_kg'] as num?)?.toDouble() ?? 0,
            reps: (log['reps_completed'] as num?)?.toInt() ?? 0,
            rir: (log['rir_actual'] as num?)?.toInt(),
            restSeconds: (log['rest_seconds_taken'] as num?)?.toInt(),
            completedAt: _date(log['completed_at']),
          ),
        );
      }
    }
    logs.sort((a, b) => a.setNumber.compareTo(b.setNumber));

    return WorkoutSessionDetail(summary: summaryFromMap(map), logs: logs);
  }

  static ExerciseProgressPoint progressFromMap(Map<String, dynamic> map) {
    final rawLogs = map['workout_logs'];
    var bestWeight = 0.0;
    var bestWeightReps = 0;
    var bestReps = 0;
    var bestRepsWeight = 0.0;
    var volume = 0.0;

    if (rawLogs is List) {
      for (final raw in rawLogs) {
        final log = Map<String, dynamic>.from(raw as Map);
        final weight = (log['weight_kg'] as num?)?.toDouble() ?? 0;
        final reps = (log['reps_completed'] as num?)?.toInt() ?? 0;

        if (weight > bestWeight ||
            (weight == bestWeight && reps > bestWeightReps)) {
          bestWeight = weight;
          bestWeightReps = reps;
        }
        if (reps > bestReps || (reps == bestReps && weight > bestRepsWeight)) {
          bestReps = reps;
          bestRepsWeight = weight;
        }

        volume += weight * reps;
      }
    }

    return ExerciseProgressPoint(
      sessionId: map['id'] as String,
      date: _date(map['start_time']),
      maxWeightKg: bestWeight,
      volumeKg: volume,
      bestWeightReps: bestWeightReps,
      bestReps: bestReps,
      bestRepsWeightKg: bestRepsWeight,
      sessionTitle: map['session_title'] as String? ?? '',
      durationSeconds: (map['duration_seconds'] as num?)?.toInt() ?? 0,
    );
  }

  static DateTime _date(Object? value) {
    if (value is String) {
      return DateTime.tryParse(value)?.toLocal() ??
          DateTime.fromMillisecondsSinceEpoch(0);
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}
