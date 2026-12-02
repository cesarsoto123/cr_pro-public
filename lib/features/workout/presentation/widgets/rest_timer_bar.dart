import 'package:flutter/material.dart';

import '../../../../app/design/app_colors.dart';
import '../../../../app/design/app_spacing.dart';
import '../../../../app/design/app_typography.dart';
import '../../domain/workout_models.dart';
import '../../domain/workout_timer.dart';

/// Inline rest timer shown under the exercise table.
///
/// The caller renders it only for the exercise that owns the future rest. It
/// collapses to nothing when the rest ends, so no stale "completed" state is
/// left on screen.
class RestTimerBar extends StatelessWidget {
  const RestTimerBar({
    super.key,
    required this.exerciseId,
    required this.set,
    required this.nowMs,
    required this.onMinus30,
    required this.onPlus30,
    required this.onSkip,
  });

  final String exerciseId;
  final ActiveSet set;
  final int nowMs;
  final VoidCallback onMinus30;
  final VoidCallback onPlus30;
  final VoidCallback onSkip;

  String get _keyBase => '${exerciseId}_${set.setNumber}';

  @override
  Widget build(BuildContext context) {
    final endsAt = set.restEndsAtMs;
    if (endsAt == null) {
      return const SizedBox.shrink();
    }

    final remaining = remainingSecondsAt(endsAt, nowMs);
    if (remaining <= 0) {
      return const SizedBox.shrink();
    }

    final completedAt = set.completedAtMs;
    final totalSeconds = completedAt != null && endsAt > completedAt
        ? ((endsAt - completedAt) / 1000).ceil()
        : set.restSeconds;
    final progress = totalSeconds <= 0
        ? 0.0
        : (remaining / totalSeconds).clamp(0.0, 1.0);
    final clock = formatClock(remaining);
    final valueLabel = remaining == 1
        ? 'Quedan 1 segundo'
        : 'Quedan $remaining segundos';

    return Semantics(
      key: Key('rest_timer_semantics_$_keyBase'),
      container: true,
      explicitChildNodes: true,
      label: 'Descanso',
      value: valueLabel,
      child: Container(
        key: Key('rest_timer_bar_$_keyBase'),
        margin: const EdgeInsets.only(top: AppSpacing.xs),
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(AppRadii.control),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.timer_outlined,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Descanso',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        clock,
                        maxLines: 1,
                        softWrap: false,
                        style: AppTypography.numeral.copyWith(
                          fontSize: 16,
                          color: AppColors.text,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: AppColors.border,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.sky,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _RestAction(
                  actionKey: Key('workout_rest_minus_$_keyBase'),
                  label: '-30 s',
                  semanticsLabel: 'Quitar 30 segundos',
                  onTap: onMinus30,
                ),
                _RestAction(
                  actionKey: Key('workout_rest_plus_$_keyBase'),
                  label: '+30 s',
                  semanticsLabel: 'Agregar 30 segundos',
                  onTap: onPlus30,
                ),
                _RestAction(
                  actionKey: Key('workout_rest_skip_$_keyBase'),
                  label: 'Saltar',
                  semanticsLabel: 'Saltar descanso',
                  color: AppColors.sky,
                  onTap: onSkip,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RestAction extends StatelessWidget {
  const _RestAction({
    required this.actionKey,
    required this.label,
    required this.semanticsLabel,
    required this.onTap,
    this.color = AppColors.textSecondary,
  });

  final Key actionKey;
  final String label;
  final String semanticsLabel;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      child: Semantics(
        key: actionKey,
        container: true,
        focusable: true,
        button: true,
        label: semanticsLabel,
        onTap: onTap,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: AppTypography.caption.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontVariations: const [FontVariation('wght', 600)],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
