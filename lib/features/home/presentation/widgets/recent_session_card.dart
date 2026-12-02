import 'package:flutter/material.dart';

import '../../../../app/design/app_colors.dart';
import '../../../../app/design/app_spacing.dart';
import '../../../../app/design/app_typography.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/utils/weight_converter.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_delta_chip.dart';
import '../../../auth/domain/weight_unit.dart';
import '../../domain/home_insights.dart';

/// Recent training card: title, relative date, summary, improvements and the
/// "Repetir" action when the session came from a template.
class RecentSessionCard extends StatelessWidget {
  const RecentSessionCard({
    super.key,
    required this.session,
    required this.onOpen,
    this.onRepeat,
    this.unit = WeightUnit.kg,
  });

  final RecentSession session;
  final VoidCallback onOpen;
  final VoidCallback? onRepeat;
  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    final shownImprovements = session.topImprovements
        .where((improvement) => improvement.kind != HomeImprovementKind.muted)
        .take(2)
        .toList();
    final hiddenImprovements = shownImprovements.isEmpty
        ? 0
        : session.improvementsCount - shownImprovements.length;

    return AppCard(
      key: Key('recent_session_${session.id}'),
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(
                        fontSize: 18,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateLabels.relativeDate(session.startTime),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (onRepeat != null)
                IconButton(
                  key: Key('recent_repeat_${session.id}'),
                  tooltip: 'Repetir ${session.title}',
                  onPressed: onRepeat,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    foregroundColor: AppColors.sky,
                  ),
                  icon: Icon(
                    Icons.replay_rounded,
                    size: 20,
                    semanticLabel: 'Repetir ${session.title}',
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsets.only(top: AppSpacing.sm),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: AppColors.textTertiary,
                    semanticLabel: 'Ver detalle',
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${DateLabels.duration(session.durationSeconds)} · '
            '${_count(session.setCount, 'serie', 'series')} · '
            '${_count(session.exerciseCount, 'ejercicio', 'ejercicios')}',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (shownImprovements.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final improvement in shownImprovements)
                  DeltaChip(
                    label: _improvementLabel(improvement),
                    kind: _deltaKind(improvement.kind),
                  ),
              ],
            ),
          ],
          if (hiddenImprovements > 0) ...[
            const SizedBox(height: 6),
            Text(
              '+$hiddenImprovements más',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _improvementLabel(HomeImprovement improvement) {
    return switch (improvement.kind) {
      HomeImprovementKind.weight =>
        '${improvement.exerciseName} +'
            '${WeightConverter.format(_displayWeight(improvement.deltaWeightKg))} '
            '${unit.label}',
      HomeImprovementKind.reps =>
        '${improvement.exerciseName} +${improvement.deltaReps} reps',
      HomeImprovementKind.muted =>
        '${improvement.exerciseName} '
            '${WeightConverter.format(_displayWeight(improvement.weightKg))} '
            '${unit.label}',
    };
  }

  double _displayWeight(double kg) {
    return unit == WeightUnit.lb
        ? WeightConverter.kgToLb(kg)
        : WeightConverter.roundKg(kg);
  }

  DeltaKind _deltaKind(HomeImprovementKind kind) {
    return switch (kind) {
      HomeImprovementKind.weight => DeltaKind.weight,
      HomeImprovementKind.reps => DeltaKind.reps,
      HomeImprovementKind.muted => DeltaKind.muted,
    };
  }

  String _count(int value, String singular, String plural) {
    return value == 1 ? '1 $singular' : '$value $plural';
  }
}
