import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/result/result.dart';
import '../../routines/data/routine_providers.dart';
import '../../routines/domain/routine_template.dart';
import '../domain/workout_models.dart';
import 'workout_controller.dart';

/// Starts a workout from a saved template, unless a session is already open.
///
/// When a session exists it is resumed instead of being overwritten. A second
/// call while the first start is still in flight is ignored so only one route
/// is pushed.
Future<void> startWorkoutFromTemplate(
  BuildContext context,
  WidgetRef ref,
  String templateId,
) async {
  final controller = ref.read(workoutProvider.notifier);
  if (controller.isStarting) {
    return;
  }

  try {
    final active = await _resolveActiveSession(ref);
    if (!context.mounted) {
      return;
    }
    if (active != null) {
      context.push('/workout');
      return;
    }

    final result = await ref
        .read(routineRepositoryProvider)
        .fetchTemplate(templateId);

    if (!context.mounted) {
      return;
    }

    switch (result) {
      case Ok<RoutineTemplate>(value: final template):
        final started = await controller.startFromTemplate(template);
        if (started && context.mounted) {
          context.push('/workout');
        }
      case Failure<RoutineTemplate>(error: final error):
        _showStartError(context, error);
    }
  } catch (error) {
    if (context.mounted) {
      _showStartError(context, error);
    }
  }
}

/// Starts an empty (freestyle) workout and opens the focused training screen.
Future<void> startFreestyleWorkout(BuildContext context, WidgetRef ref) async {
  final controller = ref.read(workoutProvider.notifier);
  if (controller.isStarting) {
    return;
  }

  try {
    final active = await _resolveActiveSession(ref);
    if (!context.mounted) {
      return;
    }
    if (active != null) {
      context.push('/workout');
      return;
    }

    final started = await controller.startFreestyle();
    if (started && context.mounted) {
      context.push('/workout');
    }
  } catch (error) {
    if (context.mounted) {
      _showStartError(context, error);
    }
  }
}

/// Opens the Entrenar module, resuming directly when a session is open.
void openTrainModule(BuildContext context, WidgetRef ref) {
  final hasActiveSession = ref.read(workoutProvider).value != null;
  context.push(hasActiveSession ? '/workout' : '/workout/start');
}

Future<ActiveSession?> _resolveActiveSession(WidgetRef ref) {
  final current = ref.read(workoutProvider);
  if (current.hasValue) {
    return Future.value(current.value);
  }
  return ref.read(workoutProvider.future);
}

void _showStartError(BuildContext context, Object error) {
  final message = error is AppError
      ? error.message
      : 'No se pudo iniciar el entrenamiento.';
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
