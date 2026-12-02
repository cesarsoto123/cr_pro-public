import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_colors.dart';
import '../../../app/design/app_spacing.dart';
import '../../../app/design/app_typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/utils/weight_converter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_delta_chip.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/error_view.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/domain/weight_unit.dart';
import '../../auth/presentation/session_controller.dart';
import '../data/history_providers.dart';
import '../domain/history_models.dart';
import '../domain/progress_models.dart';

class HistoryDetailPage extends ConsumerWidget {
  const HistoryDetailPage({
    super.key,
    required this.sessionId,
    this.legacy = false,
  });

  final String sessionId;

  /// Coach surfaces keep the previous light Material look.
  final bool legacy;

  String _weight(double kg, WeightUnit unit) {
    final value = unit == WeightUnit.kg ? kg : WeightConverter.kgToLb(kg);
    return '${WeightConverter.format(value)} ${unit.label}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(historyDetailProvider(sessionId));
    final comparison = legacy
        ? null
        : ref.watch(sessionComparisonProvider(sessionId)).value;
    final profile = ref.watch(sessionProvider).profile;
    final unit = profile?.preferredUnit ?? WeightUnit.kg;
    final canOpenProgress = profile?.role != UserRole.coach;

    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del entrenamiento')),
      body: legacy
          ? _LegacySessionDetail(sessionId: sessionId, unit: unit)
          : detailAsync.when(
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
                    : 'No se pudo cargar la sesión.',
                onRetry: () => ref.invalidate(historyDetailProvider(sessionId)),
              ),
              data: (detail) {
                final grouped = <String, List<WorkoutLogEntry>>{};
                for (final log in detail.logs) {
                  grouped.putIfAbsent(log.exerciseId, () => []).add(log);
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: [
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            detail.summary.title,
                            style: AppTypography.title.copyWith(
                              fontSize: 20,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            MaterialLocalizations.of(context).formatMediumDate(
                              detail.summary.startTime.toLocal(),
                            ),
                            style: AppTypography.secondary.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: 16,
                            runSpacing: 4,
                            children: [
                              _Stat(
                                label: 'Series',
                                value: '${detail.summary.setCount}',
                              ),
                              _Stat(
                                label: 'Duración',
                                value: DateLabels.duration(
                                  detail.summary.durationSeconds,
                                ),
                              ),
                              _Stat(
                                label: 'Tonelaje',
                                value: _weight(detail.summary.tonnageKg, unit),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    for (final entry in grouped.entries) ...[
                      _ExerciseSection(
                        exerciseId: entry.key,
                        exerciseName: entry.value.first.exerciseName,
                        logs: entry.value,
                        comparison: comparison,
                        unit: unit,
                        showProgress: canOpenProgress,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                );
              },
            ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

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
        Text(
          value,
          style: AppTypography.secondary.copyWith(
            color: AppColors.text,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _ExerciseSection extends StatelessWidget {
  const _ExerciseSection({
    required this.exerciseId,
    required this.exerciseName,
    required this.logs,
    required this.comparison,
    required this.unit,
    required this.showProgress,
  });

  final String exerciseId;
  final String exerciseName;
  final List<WorkoutLogEntry> logs;
  final SessionComparison? comparison;
  final WeightUnit unit;
  final bool showProgress;

  String _weight(double kg) {
    final value = unit == WeightUnit.kg ? kg : WeightConverter.kgToLb(kg);
    return '${WeightConverter.format(value)} ${unit.label}';
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  exerciseName,
                  style: AppTypography.title.copyWith(
                    fontSize: 16,
                    color: AppColors.text,
                  ),
                ),
              ),
              if (showProgress)
                TextButton(
                  key: Key('history_progress_$exerciseId'),
                  onPressed: () => context.push(
                    '/progress/exercises/$exerciseId',
                    extra: exerciseName,
                  ),
                  child: const Text('Ver progreso'),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (final log in logs) ...[
            _SetRow(
              key: Key('history_detail_${exerciseId}_${log.setNumber}'),
              log: log,
              previous: comparison?.previousFor(exerciseId, log.setNumber),
              weightLabel: _weight(log.weightKg),
              unit: unit,
            ),
            if (log != logs.last)
              const Divider(height: 16, color: AppColors.border),
          ],
        ],
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({
    super.key,
    required this.log,
    required this.previous,
    required this.weightLabel,
    required this.unit,
  });

  final WorkoutLogEntry log;
  final ComparisonValues? previous;
  final String weightLabel;
  final WeightUnit unit;

  String _weight(double kg) {
    final value = unit == WeightUnit.kg ? kg : WeightConverter.kgToLb(kg);
    return '${WeightConverter.format(value)} ${unit.label}';
  }

  String _deltaWeight(double kg) {
    final value = unit == WeightUnit.kg ? kg : WeightConverter.kgToLb(kg);
    return '${WeightConverter.format(value)} ${unit.label}';
  }

  @override
  Widget build(BuildContext context) {
    final previous = this.previous;
    final previousLabel =
        previous == null ||
            (previous.previousWeightKg == null && previous.previousReps == null)
        ? 'Anterior: —'
        : 'Anterior: ${previous.previousWeightKg == null ? '—' : _weight(previous.previousWeightKg!)}'
              '${previous.previousReps == null ? '' : ' × ${previous.previousReps}'}';

    final weightDelta = previous?.previousWeightKg == null
        ? null
        : log.weightKg - previous!.previousWeightKg!;
    final repsDelta = previous?.previousReps == null
        ? null
        : log.reps - previous!.previousReps!;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 58,
                child: Text(
                  'Serie ${log.setNumber}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  '$weightLabel × ${log.reps}'
                  '${log.rir == null ? '' : ' @ RIR ${log.rir}'}',
                  style: AppTypography.body.copyWith(color: AppColors.text),
                ),
              ),
              if (weightDelta != null && weightDelta.abs() > 0.001)
                DeltaChip(
                  label:
                      '${weightDelta > 0 ? '+' : '−'}'
                      '${_deltaWeight(weightDelta.abs())}',
                  kind: weightDelta > 0 ? DeltaKind.weight : DeltaKind.muted,
                ),
              if (repsDelta != null && repsDelta != 0) ...[
                const SizedBox(width: 4),
                DeltaChip(
                  label: '${repsDelta > 0 ? '+' : '−'}${repsDelta.abs()} reps',
                  kind: repsDelta > 0 ? DeltaKind.reps : DeltaKind.muted,
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            previousLabel,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Light Material detail used by the coach experience.
class _LegacySessionDetail extends ConsumerWidget {
  const _LegacySessionDetail({required this.sessionId, required this.unit});

  final String sessionId;
  final WeightUnit unit;

  String _weight(double kg) {
    final value = unit == WeightUnit.kg ? kg : WeightConverter.kgToLb(kg);
    return '${WeightConverter.format(value)} ${unit.label}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(historyDetailProvider(sessionId));

    return detailAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => ErrorView(
        message: error is AppError
            ? error.message
            : 'No se pudo cargar la sesión.',
        onRetry: () => ref.invalidate(historyDetailProvider(sessionId)),
      ),
      data: (detail) {
        final grouped = <String, List<WorkoutLogEntry>>{};
        for (final log in detail.logs) {
          grouped.putIfAbsent(log.exerciseId, () => []).add(log);
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          children: [
            Card(
              child: ListTile(
                title: Text(detail.summary.title),
                subtitle: Text(
                  MaterialLocalizations.of(context)
                      .formatMediumDate(detail.summary.startTime.toLocal()),
                ),
                isThreeLine: true,
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.summarize_outlined),
                title: const Text('Resumen'),
                subtitle: Text(
                  '${detail.summary.setCount} series · '
                  '${DateLabels.duration(detail.summary.durationSeconds)} · '
                  '${_weight(detail.summary.tonnageKg)}',
                ),
              ),
            ),
            for (final entry in grouped.entries)
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.value.first.exerciseName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      for (final log in entry.value)
                        Padding(
                          key: Key(
                            'history_detail_${entry.key}_${log.setNumber}',
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 64,
                                child: Text('Serie ${log.setNumber}'),
                              ),
                              Expanded(
                                child: Text(
                                  '${_weight(log.weightKg)} × '
                                  '${log.reps}',
                                ),
                              ),
                              if (log.rir != null)
                                Text(
                                  'RIR ${log.rir}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
