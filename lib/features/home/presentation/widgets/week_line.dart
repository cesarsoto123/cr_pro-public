import 'package:flutter/material.dart';

import '../../../../app/design/app_colors.dart';
import '../../../../app/design/app_spacing.dart';
import '../../../../app/design/app_typography.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/home_insights.dart';
import 'mini_trend.dart';

/// One-line week summary: the seven-day strip, session count, weekly
/// improvements and the six-week mini trend.
class WeekLine extends StatelessWidget {
  const WeekLine({super.key, required this.insights, this.now});

  final HomeInsights insights;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final reference = now ?? DateTime.now();
    final today = _day(reference);
    final weekStart = _day(insights.weekStart);
    final days = [
      for (var index = 0; index < 7; index++) _addDays(weekStart, index),
    ];
    final trainedDays = {
      for (final day in insights.trainedDays) _day(day).toIso8601String(),
    };
    final goal = insights.weeklyGoal;
    final complete = goal > 0 && insights.sessionsCount >= goal;
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final card = AppCard(
      key: const Key('week_line'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 400),
            curve: Curves.linear,
            builder: (context, progress, _) {
              return Row(
                children: [
                  for (var index = 0; index < days.length; index++)
                    Expanded(
                      child: _WeekDay(
                        index: index,
                        date: days[index],
                        isToday: _isSameDay(days[index], today),
                        isTrained: trainedDays.contains(
                          days[index].toIso8601String(),
                        ),
                        fillProgress: _dayProgress(progress, index),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          LayoutBuilder(
            builder: (context, constraints) {
              final stats = Wrap(
                spacing: AppSpacing.sm,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      TweenAnimationBuilder<int>(
                        tween: IntTween(begin: 0, end: insights.sessionsCount),
                        duration: disableAnimations
                            ? Duration.zero
                            : const Duration(milliseconds: 600),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) {
                          return Text(
                            '$value/$goal',
                            style: AppTypography.stat.copyWith(
                              fontSize: 28,
                              color: AppColors.text,
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 4),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          'sesiones',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    _improvementsLabel(insights.improvements.length),
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (insights.prCount > 0)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.bolt_rounded,
                          size: 14,
                          color: AppColors.record,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          insights.prCount == 1
                              ? '1 récord'
                              : '${insights.prCount} récords',
                          style: AppTypography.caption.copyWith(
                            color: AppColors.record,
                            fontWeight: FontWeight.w600,
                            fontVariations: const [FontVariation('wght', 600)],
                          ),
                        ),
                      ],
                    ),
                ],
              );

              if (constraints.maxWidth < 300) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    stats,
                    const SizedBox(height: AppSpacing.xs),
                    Align(
                      alignment: Alignment.centerRight,
                      child: MiniTrend(
                        key: const Key('week_line_trend'),
                        points: insights.weeklySeries,
                        height: 20,
                      ),
                    ),
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: stats),
                  const SizedBox(width: AppSpacing.xs),
                  MiniTrend(
                    key: const Key('week_line_trend'),
                    points: insights.weeklySeries,
                    height: 20,
                  ),
                ],
              );
            },
          ),
          if (complete) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  size: 16,
                  color: AppColors.sky,
                ),
                const SizedBox(width: 6),
                Text(
                  'Semana completa',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.sky,
                    fontWeight: FontWeight.w600,
                    fontVariations: const [FontVariation('wght', 600)],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );

    if (!complete) {
      return card;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.card),
        boxShadow: [
          BoxShadow(
            color: AppColors.sky.withValues(alpha: 0.10),
            blurRadius: 24,
          ),
        ],
      ),
      child: card,
    );
  }

  static double _dayProgress(double progress, int index) {
    final start = index * 0.07;
    return Curves.easeOutCubic.transform(
      ((progress - start) / 0.32).clamp(0.0, 1.0),
    );
  }

  static String _improvementsLabel(int count) {
    if (count <= 0) {
      return 'Sin mejoras';
    }
    if (count == 1) {
      return '+1 mejora';
    }
    return '+$count mejoras';
  }

  static DateTime _day(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  static DateTime _addDays(DateTime date, int days) {
    return DateTime(date.year, date.month, date.day + days);
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _WeekDay extends StatelessWidget {
  const _WeekDay({
    required this.index,
    required this.date,
    required this.isToday,
    required this.isTrained,
    required this.fillProgress,
  });

  final int index;
  final DateTime date;
  final bool isToday;
  final bool isTrained;
  final double fillProgress;

  @override
  Widget build(BuildContext context) {
    final labelColor = isToday ? AppColors.sky : AppColors.textSecondary;

    return Semantics(
      key: Key('week_day_$index'),
      excludeSemantics: true,
      label:
          '${DateLabels.shortWeekday(date)} ${date.day}: '
          '${isTrained ? 'entrenado' : 'sin entrenar'}'
          '${isToday ? ', hoy' : ''}',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            DateLabels.weekdayLetter(date),
            style: AppTypography.caption.copyWith(
              color: labelColor,
              fontWeight: FontWeight.w600,
              fontVariations: const [FontVariation('wght', 600)],
            ),
          ),
          const SizedBox(height: 6),
          Container(
            key: isToday ? const Key('week_day_today') : null,
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isTrained
                  ? AppColors.sky.withValues(alpha: 0.14 * fillProgress)
                  : Colors.transparent,
              border: isToday
                  ? Border.all(color: AppColors.sky, width: 1.5)
                  : null,
            ),
            child: Center(
              child: isTrained
                  ? Transform.scale(
                      scale: fillProgress,
                      child: Container(
                        key: Key('week_day_${index}_trained'),
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.sky,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
