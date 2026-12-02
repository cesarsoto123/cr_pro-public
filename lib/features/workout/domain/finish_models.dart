import '../../routines/domain/routine_template.dart';
import 'workout_models.dart';

enum FinishChoice {
  saveValues,
  updateTemplateFull,
  updateTemplateValues,
  saveAsTemplate,
}

class FinishRequest {
  const FinishRequest({
    required this.session,
    required this.choice,
    this.templateTitle,
    this.detachTemplate = false,
  });

  final ActiveSession session;
  final FinishChoice choice;
  final String? templateTitle;

  /// When the source template no longer exists, the history entry is saved
  /// without a `routine_id` instead of blocking the finish flow.
  final bool detachTemplate;

  String? get routineId => detachTemplate ? null : session.routineId;

  String get templateMode => switch (choice) {
    FinishChoice.saveValues => 'none',
    FinishChoice.updateTemplateFull => 'full',
    FinishChoice.updateTemplateValues => 'values',
    FinishChoice.saveAsTemplate => 'new',
  };

  bool get saveValues => choice == FinishChoice.saveValues;

  bool get updateTemplateFull => choice == FinishChoice.updateTemplateFull;

  bool get updateTemplateValues => choice == FinishChoice.updateTemplateValues;

  bool get saveAsTemplate => choice == FinishChoice.saveAsTemplate;

  List<Map<String, dynamic>> get logs {
    return [
      for (final exercise in session.exercises)
        for (final set in exercise.sets)
          if (set.completed && set.reps != null && set.reps! > 0)
            {
              'exercise_id': exercise.exerciseId,
              'set_number': set.setNumber,
              'weight_kg': set.weightKg ?? 0,
              'reps_completed': set.reps,
              'rir_actual': set.rir,
              'rest_seconds_taken': set.restSeconds,
              'completed_at': set.completedAtMs == null
                  ? null
                  : DateTime.fromMillisecondsSinceEpoch(set.completedAtMs!)
                        .toUtc()
                        .toIso8601String(),
            },
    ];
  }

  List<Map<String, dynamic>> get structure {
    return [
      for (final exercise in session.exercises)
        {
          'exercise_id': exercise.exerciseId,
          'sets': [
            for (final set in exercise.sets)
              {
                'target_weight_kg': set.weightKg,
                'target_reps': set.reps ?? 1,
                'target_rir': set.rir,
                'rest_seconds': set.restSeconds,
              },
          ],
        },
    ];
  }
}

class FinishResult {
  const FinishResult({this.sessionId, this.templateId});

  final String? sessionId;
  final String? templateId;
}

abstract final class WorkoutChangeDetector {
  static bool isEmpty(ActiveSession session) {
    return session.exercises.isEmpty ||
        !session.exercises.any(
          (exercise) => exercise.sets.any((set) => set.completed),
        );
  }

  /// Completed sets that would be logged with 0 weight.
  ///
  /// The app has bodyweight exercises, so 0 is valid, but it must be an
  /// explicit choice; silently saving an empty weight column hides mistakes.
  static int zeroWeightCompletedSets(ActiveSession session) {
    var count = 0;
    for (final exercise in session.exercises) {
      for (final set in exercise.sets) {
        if (set.completed &&
            set.reps != null &&
            set.reps! > 0 &&
            (set.weightKg ?? 0) <= 0) {
          count++;
        }
      }
    }
    return count;
  }

  static bool hasStructuralChanges(
    ActiveSession session,
    RoutineTemplate template,
  ) {
    if (session.exercises.length != template.exercises.length) {
      return true;
    }

    for (var i = 0; i < session.exercises.length; i++) {
      final active = session.exercises[i];
      final planned = template.exercises[i];
      if (active.exerciseId != planned.exerciseId) {
        return true;
      }
      if (active.sets.length != planned.sets.length) {
        return true;
      }
    }

    return false;
  }
}
