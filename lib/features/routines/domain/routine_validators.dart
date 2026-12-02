import 'routine_exercise.dart';

abstract final class RoutineValidators {
  static String? title(String? value) {
    final title = value?.trim() ?? '';
    if (title.isEmpty) {
      return 'El título es obligatorio.';
    }
    if (title.length > 100) {
      return 'El título no puede superar los 100 caracteres.';
    }
    return null;
  }

  static String? weight(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return null;
    }
    final parsed = double.tryParse(text.replaceAll(',', '.'));
    if (parsed == null) {
      return 'Ingresa un peso válido.';
    }
    if (parsed < 0) {
      return 'El peso no puede ser negativo.';
    }
    return null;
  }

  static String? reps(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null) {
      return 'Las repeticiones son obligatorias.';
    }
    if (parsed <= 0) {
      return 'Las repeticiones deben ser mayores que cero.';
    }
    return null;
  }

  static String? rir(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return null;
    }
    final parsed = int.tryParse(text);
    if (parsed == null) {
      return 'El RIR debe ser un número entero.';
    }
    if (parsed < 0 || parsed > 5) {
      return 'El RIR debe estar entre 0 y 5.';
    }
    return null;
  }

  static String? rest(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '');
    if (parsed == null) {
      return 'El descanso es obligatorio.';
    }
    if (parsed <= 0) {
      return 'El descanso debe ser mayor que cero.';
    }
    return null;
  }
}

class RoutineDraft {
  const RoutineDraft({required this.title, required this.exercises});

  final String title;
  final List<RoutineExercise> exercises;

  String? validate() {
    final titleError = RoutineValidators.title(title);
    if (titleError != null) {
      return titleError;
    }

    if (exercises.isEmpty) {
      return 'Agrega al menos un ejercicio.';
    }

    final exerciseIds = <String>{};
    for (final exercise in exercises) {
      if (!exerciseIds.add(exercise.exerciseId)) {
        return 'No puedes repetir el mismo ejercicio.';
      }
      if (exercise.sets.isEmpty) {
        return 'Cada ejercicio debe tener al menos una serie.';
      }
      for (final set in exercise.sets) {
        if (set.targetReps <= 0) {
          return 'Las repeticiones deben ser mayores que cero.';
        }
        if (set.restSeconds <= 0) {
          return 'El descanso debe ser mayor que cero.';
        }
        final rir = set.targetRir;
        if (rir != null && (rir < 0 || rir > 5)) {
          return 'El RIR debe estar entre 0 y 5.';
        }
        final weight = set.targetWeightKg;
        if (weight != null && weight < 0) {
          return 'El peso no puede ser negativo.';
        }
      }
    }

    return null;
  }

  List<Map<String, dynamic>> toRpcPayload() {
    return [
      for (final exercise in exercises)
        {
          'exercise_id': exercise.exerciseId,
          'sets': [
            for (final set in exercise.sets)
              {
                'target_weight_kg': set.targetWeightKg,
                'target_reps': set.targetReps,
                'target_rir': set.targetRir,
                'rest_seconds': set.restSeconds,
              },
          ],
        },
    ];
  }
}
