import 'package:flutter/material.dart';

import '../../../../app/design/app_colors.dart';
import '../../../../app/design/app_spacing.dart';
import '../../../../app/design/app_typography.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/home_insights.dart';

/// "Siguiente" card: suggested routine with a direct start and the path to the
/// training module. Falls back to creating a first routine when none exist.
class NextWorkoutCard extends StatelessWidget {
  const NextWorkoutCard({
    super.key,
    required this.next,
    required this.onStart,
    required this.onChoose,
    required this.onCreate,
  });

  final NextRoutine? next;
  final VoidCallback onStart;
  final VoidCallback onChoose;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final routine = next;

    return AppCard(
      key: const Key('next_workout_card'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: routine != null
          ? _SuggestedRoutine(
              routine: routine,
              onStart: onStart,
              onChoose: onChoose,
            )
          : _CreateFirstRoutine(onCreate: onCreate),
    );
  }
}

class _SuggestedRoutine extends StatelessWidget {
  const _SuggestedRoutine({
    required this.routine,
    required this.onStart,
    required this.onChoose,
  });

  final NextRoutine routine;
  final VoidCallback onStart;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final duration = routine.avgDurationSeconds;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Siguiente',
          style: AppTypography.label.copyWith(color: AppColors.sky),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          routine.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.headline.copyWith(
            fontSize: 24,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _routineMeta(routine.exerciseCount, duration),
          style: AppTypography.secondary.copyWith(
            color: AppColors.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        if (routine.lastTrainedAt != null) ...[
          const SizedBox(height: 2),
          Text(
            'Última vez: ${DateLabels.relativeDate(routine.lastTrainedAt!)}',
            style: AppTypography.caption.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        AppPrimaryButton(
          key: const Key('next_start'),
          label: 'Empezar',
          icon: Icons.play_arrow_rounded,
          onPressed: onStart,
        ),
        const SizedBox(height: 4),
        AppGhostButton(
          key: const Key('next_choose'),
          label: 'Elegir otra',
          onPressed: onChoose,
        ),
      ],
    );
  }
}

class _CreateFirstRoutine extends StatelessWidget {
  const _CreateFirstRoutine({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Siguiente',
          style: AppTypography.label.copyWith(color: AppColors.sky),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Crea tu primera rutina',
          style: AppTypography.title.copyWith(
            fontSize: 20,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Aún no tienes plantillas. Crea una o empieza con una sesión vacía.',
          style: AppTypography.secondary.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppPrimaryButton(
          key: const Key('next_create'),
          label: 'Crear rutina',
          icon: Icons.add_rounded,
          onPressed: onCreate,
        ),
      ],
    );
  }
}

String _routineMeta(int exerciseCount, int? durationSeconds) {
  final exercises = exerciseCount == 1
      ? '1 ejercicio'
      : '$exerciseCount ejercicios';
  if (durationSeconds == null) {
    return exercises;
  }
  return '$exercises · ~${DateLabels.duration(durationSeconds)}';
}
