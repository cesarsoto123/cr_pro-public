import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_colors.dart';
import '../../../app/design/app_spacing.dart';
import '../../../app/design/app_typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/utils/weight_converter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_chip.dart';
import '../../../core/widgets/app_delta_chip.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/error_view.dart';
import '../../auth/domain/weight_unit.dart';
import '../../auth/presentation/session_controller.dart';
import '../data/history_providers.dart';
import '../domain/history_models.dart';
import 'widgets/progress_chart.dart';

/// Per-exercise detail: best values, weight/reps trend and session history.
class ExerciseProgressPage extends ConsumerStatefulWidget {
  const ExerciseProgressPage({
    super.key,
    required this.exerciseId,
    this.exerciseName,
  });

  final String exerciseId;
  final String? exerciseName;

  @override
  ConsumerState<ExerciseProgressPage> createState() =>
      _ExerciseProgressPageState();
}

class _ExerciseProgressPageState extends ConsumerState<ExerciseProgressPage> {
  bool _weightMetric = true;

  @override
  Widget build(BuildContext context) {
    final pointsAsync = ref.watch(
      progressProvider((exerciseId: widget.exerciseId, clientId: null)),
    );
    final unit =
        ref.watch(sessionProvider).profile?.preferredUnit ?? WeightUnit.kg;

    return Scaffold(
      appBar: AppBar(title: Text(widget.exerciseName ?? 'Progreso')),
      body: pointsAsync.when(
        loading: () => ListView(
          padding: const EdgeInsets.all(20),
          children: const [
            AppSkeleton(height: 96),
            SizedBox(height: 12),
            AppSkeleton(height: 180),
          ],
        ),
        error: (error, _) => ErrorView(
          message: error is AppError
              ? error.message
              : 'No se pudo cargar el progreso.',
          onRetry: () => ref.invalidate(
            progressProvider((exerciseId: widget.exerciseId, clientId: null)),
          ),
        ),
        data: (points) {
          if (points.isEmpty) {
            return const AppEmptyState(
              title: 'Aún no hay registros',
              body:
                  'Completa una sesión con este ejercicio para ver su '
                  'evolución.',
              action: SizedBox.shrink(),
            );
          }

          final asc = [...points]..sort((a, b) => a.date.compareTo(b.date));
          final desc = [...points]..sort((a, b) => b.date.compareTo(a.date));
          final bestWeight = asc
              .map((point) => point.maxWeightKg)
              .reduce((a, b) => a > b ? a : b);
          final bestReps = asc
              .map((point) => point.bestReps)
              .reduce((a, b) => a > b ? a : b);
          final values = _weightMetric
              ? asc.map((point) => point.maxWeightKg).toList()
              : asc.map((point) => point.bestReps.toDouble()).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: _BestValue(
                        label: 'Mejor peso',
                        value: _weight(bestWeight, unit),
                      ),
                    ),
                    Expanded(
                      child: _BestValue(
                        label: 'Mejores reps',
                        value: '$bestReps',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  AppChip(
                    key: const Key('progress_metric_weight'),
                    label: 'Peso',
                    selected: _weightMetric,
                    onTap: () => setState(() => _weightMetric = true),
                  ),
                  const SizedBox(width: 8),
                  AppChip(
                    key: const Key('progress_metric_reps'),
                    label: 'Reps',
                    selected: !_weightMetric,
                    onTap: () => setState(() => _weightMetric = false),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProgressChart(
                      values: values,
                      color: _weightMetric ? AppColors.sky : AppColors.reps,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _weightMetric
                          ? 'Mejor peso por sesión'
                          : 'Mejores reps por sesión',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Sesiones',
                style: AppTypography.title.copyWith(
                  fontSize: 18,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final (index, point) in desc.indexed) ...[
                if (index > 0) const SizedBox(height: AppSpacing.sm),
                _SessionPointRow(
                  key: Key('progress_session_${point.sessionId}'),
                  point: point,
                  previous: index + 1 < desc.length ? desc[index + 1] : null,
                  unit: unit,
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  String _weight(double kg, WeightUnit unit) {
    final value = unit == WeightUnit.kg ? kg : WeightConverter.kgToLb(kg);
    return '${WeightConverter.format(value)} ${unit.label}';
  }
}

class _BestValue extends StatelessWidget {
  const _BestValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.numeral.copyWith(
            fontSize: 24,
            color: AppColors.text,
          ),
        ),
      ],
    );
  }
}

class _SessionPointRow extends StatelessWidget {
  const _SessionPointRow({
    super.key,
    required this.point,
    required this.previous,
    required this.unit,
  });

  final ExerciseProgressPoint point;
  final ExerciseProgressPoint? previous;
  final WeightUnit unit;

  String _weight(double kg) {
    final value = unit == WeightUnit.kg ? kg : WeightConverter.kgToLb(kg);
    return '${WeightConverter.format(value)} ${unit.label}';
  }

  @override
  Widget build(BuildContext context) {
    final previous = this.previous;
    final weightDelta = previous == null
        ? null
        : point.maxWeightKg - previous.maxWeightKg;
    final repsDelta = previous == null
        ? null
        : point.bestReps - previous.bestReps;

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${DateLabels.relativeDate(point.date)} · '
            '${DateLabels.duration(point.durationSeconds)}',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${_weight(point.maxWeightKg)} × ${point.bestWeightReps}',
                style: AppTypography.numeral.copyWith(
                  fontSize: 18,
                  color: AppColors.text,
                ),
              ),
              Text(
                '${point.bestReps} reps · ${_weight(point.bestRepsWeightKg)}',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (weightDelta != null && weightDelta.abs() > 0.001)
                DeltaChip(
                  label:
                      '${weightDelta > 0 ? '+' : '−'}'
                      '${_weight(weightDelta.abs())}',
                  kind: weightDelta > 0 ? DeltaKind.weight : DeltaKind.muted,
                ),
              if (repsDelta != null && repsDelta != 0)
                DeltaChip(
                  label: '${repsDelta > 0 ? '+' : '−'}${repsDelta.abs()} reps',
                  kind: repsDelta > 0 ? DeltaKind.reps : DeltaKind.muted,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
