import '../domain/routine_exercise.dart';
import '../domain/routine_target_set.dart';
import '../domain/routine_template.dart';
import '../domain/routine_template_summary.dart';

abstract final class RoutineMapper {
  static RoutineTemplateSummary summaryFromMap(Map<String, dynamic> map) {
    final rawExercises = map['routine_exercises'];
    final exerciseMaps = rawExercises is List
        ? rawExercises
              .whereType<Map>()
              .map((raw) => Map<String, dynamic>.from(raw))
              .toList()
        : <Map<String, dynamic>>[];
    exerciseMaps.sort(
      (a, b) => (a['sort_order'] as num? ?? 0).compareTo(
        b['sort_order'] as num? ?? 0,
      ),
    );

    final exerciseNames = <String>[];
    for (final exercise in exerciseMaps) {
      final nested = exercise['exercises'];
      if (nested is Map && nested['name'] is String) {
        exerciseNames.add(nested['name'] as String);
      }
    }

    return RoutineTemplateSummary(
      id: map['id'] as String,
      title: map['title'] as String? ?? '',
      exerciseCount: exerciseMaps.length,
      updatedAt: _parseDate(map['updated_at']),
      exerciseNames: exerciseNames,
    );
  }

  static RoutineTemplate templateFromMap(Map<String, dynamic> map) {
    final rawExercises = map['routine_exercises'];
    final exercises = <RoutineExercise>[];

    if (rawExercises is List) {
      for (final raw in rawExercises) {
        final exerciseMap = Map<String, dynamic>.from(raw as Map);
        final nestedExercise = exerciseMap['exercises'];
        final exerciseName = nestedExercise is Map
            ? nestedExercise['name'] as String?
            : null;

        final sets = <RoutineTargetSet>[];
        final rawSets = exerciseMap['routine_target_sets'];
        if (rawSets is List) {
          for (final rawSet in rawSets) {
            final setMap = Map<String, dynamic>.from(rawSet as Map);
            sets.add(
              RoutineTargetSet(
                id: setMap['id'] as String?,
                setNumber: (setMap['set_number'] as num?)?.toInt() ?? 0,
                targetWeightKg: (setMap['target_weight_kg'] as num?)
                    ?.toDouble(),
                targetReps: (setMap['target_reps'] as num?)?.toInt() ?? 0,
                targetRir: (setMap['target_rir'] as num?)?.toInt(),
                restSeconds: (setMap['rest_seconds'] as num?)?.toInt() ?? 90,
              ),
            );
          }
        }
        sets.sort((a, b) => a.setNumber.compareTo(b.setNumber));

        exercises.add(
          RoutineExercise(
            id: exerciseMap['id'] as String?,
            exerciseId: exerciseMap['exercise_id'] as String? ?? '',
            exerciseName: exerciseName ?? 'Ejercicio',
            sortOrder: (exerciseMap['sort_order'] as num?)?.toInt() ?? 0,
            sets: sets,
          ),
        );
      }
    }

    exercises.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return RoutineTemplate(
      id: map['id'] as String,
      title: map['title'] as String? ?? '',
      exercises: exercises,
      updatedAt: _parseDate(map['updated_at']),
    );
  }

  static DateTime _parseDate(Object? value) {
    if (value is String) {
      return DateTime.tryParse(value)?.toLocal() ??
          DateTime.fromMillisecondsSinceEpoch(0);
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}
