import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_colors.dart';
import '../../../app/design/app_spacing.dart';
import '../../../app/design/app_typography.dart';
import '../../../app/widgets/app_shell.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/utils/weight_converter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_chip.dart';
import '../../../core/widgets/app_delta_chip.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/error_view.dart';
import '../../auth/domain/weight_unit.dart';
import '../../auth/presentation/session_controller.dart';
import '../../workout/presentation/workout_controller.dart';
import '../../workout/presentation/workout_start.dart';
import '../data/history_providers.dart';
import '../domain/progress_models.dart';
import 'widgets/sessions_view.dart';

/// Progreso hub: trained exercises and chronological sessions.
class ProgressPage extends ConsumerStatefulWidget {
  const ProgressPage({super.key});

  @override
  ConsumerState<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends ConsumerState<ProgressPage> {
  final TextEditingController _search = TextEditingController();
  int _segment = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _goToTab(int index) {
    switch (index) {
      case 0:
        context.go('/home');
        return;
      case 3:
        context.go('/templates');
        return;
      case 4:
        context.go('/profile');
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeSession = ref.watch(workoutProvider).value;

    return AppShell(
      selectedIndex: 1,
      hasActiveSession: activeSession != null,
      onTrain: () => openTrainModule(context, ref),
      onDestinationSelected: _goToTab,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Progreso',
                  key: const Key('progress_title'),
                  style: AppTypography.headline.copyWith(color: AppColors.text),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tus ejercicios y sesiones, semana a semana.',
                  style: AppTypography.secondary.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                AppChip(
                  key: const Key('progress_segment_exercises'),
                  label: 'Ejercicios',
                  selected: _segment == 0,
                  onTap: () => setState(() => _segment = 0),
                ),
                const SizedBox(width: 8),
                AppChip(
                  key: const Key('progress_segment_sessions'),
                  label: 'Sesiones',
                  selected: _segment == 1,
                  onTap: () => setState(() => _segment = 1),
                ),
              ],
            ),
          ),
          Expanded(
            child: _segment == 0
                ? _ExercisesTab(
                    query: _search.text,
                    onQueryChanged: (value) => setState(() {}),
                    controller: _search,
                  )
                : const SessionsView(),
          ),
        ],
      ),
    );
  }
}

class _ExercisesTab extends ConsumerWidget {
  const _ExercisesTab({
    required this.query,
    required this.onQueryChanged,
    required this.controller,
  });

  final String query;
  final ValueChanged<String> onQueryChanged;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercisesAsync = ref.watch(trainedExercisesProvider);
    final unit =
        ref.watch(sessionProvider).profile?.preferredUnit ?? WeightUnit.kg;

    return exercisesAsync.when(
      loading: () => ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (_, _) => const AppSkeleton(height: 88),
      ),
      error: (error, _) => ErrorView(
        message: error is AppError
            ? error.message
            : 'No se pudo cargar tu progreso.',
        onRetry: () => ref.invalidate(trainedExercisesProvider),
      ),
      data: (exercises) {
        final normalized = query.trim().toLowerCase();
        final filtered = normalized.isEmpty
            ? exercises
            : exercises
                  .where(
                    (item) =>
                        item.name.toLowerCase().contains(normalized) ||
                        item.muscleGroup.toLowerCase().contains(normalized),
                  )
                  .toList();
        if (exercises.isEmpty) {
          return AppEmptyState(
            title: 'Aún no hay ejercicios',
            body:
                'Cuando registres tus primeras series aparecerán aquí con '
                'su mejor peso y sus reps.',
            action: AppSecondaryButton(
              label: 'Ir a Hoy',
              onPressed: () => context.go('/home'),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: TextField(
                key: const Key('progress_search'),
                controller: controller,
                onChanged: onQueryChanged,
                style: AppTypography.body.copyWith(color: AppColors.text),
                decoration: const InputDecoration(
                  hintText: 'Buscar ejercicio',
                  prefixIcon: Icon(Icons.search, size: 20),
                ),
              ),
            ),
            if (filtered.isEmpty)
              Expanded(
                child: AppEmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Sin resultados',
                  body: 'No hay ejercicios que coincidan con la búsqueda.',
                  action: TextButton(
                    key: const Key('progress_clear_search'),
                    onPressed: () {
                      controller.clear();
                      onQueryChanged('');
                    },
                    child: const Text('Limpiar búsqueda'),
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return _ExerciseRow(
                      key: Key('progress_exercise_${item.exerciseId}'),
                      item: item,
                      unit: unit,
                      onTap: () => context.push(
                        '/progress/exercises/${item.exerciseId}',
                        extra: item.name,
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({
    super.key,
    required this.item,
    required this.unit,
    required this.onTap,
  });

  final TrainedExerciseSummary item;
  final WeightUnit unit;
  final VoidCallback onTap;

  String _weight(double kg) {
    final value = unit == WeightUnit.kg ? kg : WeightConverter.kgToLb(kg);
    return '${WeightConverter.format(value)} ${unit.label}';
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
              ),
              if (item.deltaWeightKg != null) ...[
                const SizedBox(width: AppSpacing.xs),
                _DeltaSpark(
                  key: Key('progress_spark_${item.exerciseId}'),
                  delta: item.deltaWeightKg!,
                ),
              ],
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textTertiary,
                semanticLabel: 'Ver progreso',
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${item.muscleGroup} · '
            '${DateLabels.relativeDate(item.lastTrainedAt)}',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${_weight(item.bestWeightKg)} × ${item.bestWeightReps}',
                style: AppTypography.numeral.copyWith(
                  fontSize: 18,
                  color: AppColors.text,
                ),
              ),
              Text(
                '${item.bestReps} reps · ${_weight(item.bestRepsWeightKg)}',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (item.deltaWeightKg != null &&
                  item.deltaWeightKg!.abs() > 0.001)
                DeltaChip(
                  label:
                      '${item.deltaWeightKg! > 0 ? '+' : '−'}'
                      '${_weight(item.deltaWeightKg!.abs())}',
                  kind: item.deltaWeightKg! > 0
                      ? DeltaKind.weight
                      : DeltaKind.muted,
                ),
              if (item.deltaReps != null && item.deltaReps != 0)
                DeltaChip(
                  label:
                      '${item.deltaReps! > 0 ? '+' : '−'}'
                      '${item.deltaReps!.abs()} reps',
                  kind: item.deltaReps! > 0 ? DeltaKind.reps : DeltaKind.muted,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Two-point trend derived from the real latest delta (previous → current).
class _DeltaSpark extends StatelessWidget {
  const _DeltaSpark({super.key, required this.delta});

  final double delta;

  @override
  Widget build(BuildContext context) {
    final positive = delta > 0.001;
    final negative = delta < -0.001;
    final color = positive
        ? AppColors.sky
        : negative
        ? AppColors.textTertiary
        : AppColors.textSecondary;

    return SizedBox(
      width: 34,
      height: 18,
      child: CustomPaint(
        painter: _DeltaSparkPainter(up: positive, down: negative, color: color),
      ),
    );
  }
}

class _DeltaSparkPainter extends CustomPainter {
  const _DeltaSparkPainter({
    required this.up,
    required this.down,
    required this.color,
  });

  final bool up;
  final bool down;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final startY = up
        ? size.height - 3
        : down
        ? 3.0
        : size.height / 2;
    final endY = up
        ? 3.0
        : down
        ? size.height - 3
        : size.height / 2;

    final path = Path()
      ..moveTo(2, startY)
      ..lineTo(size.width - 3, endY);

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(size.width - 3, endY),
      2.5,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _DeltaSparkPainter oldDelegate) {
    return oldDelegate.up != up ||
        oldDelegate.down != down ||
        oldDelegate.color != color;
  }
}
