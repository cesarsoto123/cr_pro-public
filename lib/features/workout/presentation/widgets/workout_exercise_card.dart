import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/design/app_colors.dart';
import '../../../../app/design/app_spacing.dart';
import '../../../../app/design/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../auth/domain/weight_unit.dart';
import '../../data/workout_providers.dart';
import '../../domain/workout_models.dart';
import 'rest_timer_bar.dart';
import 'workout_set_row.dart';

/// Width at which the set table switches from stacked rows to full columns.
const double workoutTableBreakpoint = 600;

/// One exercise inside the active workout.
///
/// Shows every set as an editable row, the previous-session value, an inline
/// rest bar and the actions to delete or add sets.
class WorkoutExerciseCard extends ConsumerWidget {
  const WorkoutExerciseCard({
    super.key,
    required this.exercise,
    required this.unit,
    required this.nowMs,
    required this.onUpdate,
    required this.onToggle,
    required this.onAddSet,
    required this.onDeleteSet,
    required this.onAdjustRest,
    required this.onSkipRest,
    this.activeRestSetNumber,
    this.onNameLongPress,
    this.onReplaceExercise,
    this.onDeleteExercise,
    this.onReorder,
  });

  final ActiveExercise exercise;
  final WeightUnit unit;
  final ValueListenable<int> nowMs;
  final ValueChanged<ActiveSet> onUpdate;
  final void Function(int setNumber, bool completed) onToggle;
  final VoidCallback onAddSet;

  /// Deletes by the stable set id; returns false when the set cannot be
  /// removed (for example, it is the last one).
  final Future<bool> Function(String clientSetId) onDeleteSet;
  final void Function(int setNumber, int delta) onAdjustRest;
  final ValueChanged<int> onSkipRest;
  final int? activeRestSetNumber;
  final VoidCallback? onNameLongPress;
  final VoidCallback? onReplaceExercise;
  final VoidCallback? onDeleteExercise;
  final VoidCallback? onReorder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ghostsAsync = ref.watch(ghostProvider(exercise.exerciseId));
    final List<GhostSet> ghosts;
    final GhostLoadStatus ghostStatus;
    if (ghostsAsync.hasValue) {
      ghosts = ghostsAsync.requireValue;
      ghostStatus = GhostLoadStatus.loaded;
    } else if (ghostsAsync.hasError) {
      ghosts = const <GhostSet>[];
      ghostStatus = GhostLoadStatus.error;
    } else {
      ghosts = const <GhostSet>[];
      ghostStatus = GhostLoadStatus.loading;
    }

    final sets = [...exercise.sets]
      ..sort((a, b) => a.setNumber.compareTo(b.setNumber));
    final compact = MediaQuery.sizeOf(context).width < workoutTableBreakpoint;

    ActiveSet? restSet;
    if (activeRestSetNumber != null) {
      for (final set in sets) {
        if (set.setNumber == activeRestSetNumber) {
          restSet = set;
          break;
        }
      }
    }

    return AppCard(
      key: Key('workout_exercise_${exercise.exerciseId}'),
      padding: EdgeInsets.all(compact ? 12 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPress: onNameLongPress,
                  child: Semantics(
                    hint: 'Mantén presionado para reordenar',
                    child: Text(
                      exercise.name,
                      style: AppTypography.title.copyWith(
                        fontSize: compact ? 16 : 18,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                _setsLabel(sets.length),
                style: AppTypography.caption.copyWith(
                  fontSize: compact ? 11 : 12,
                  color: AppColors.textSecondary,
                ),
              ),
              if (onReplaceExercise != null ||
                  onDeleteExercise != null ||
                  onReorder != null)
                _buildExerciseMenu(),
            ],
          ),
          SizedBox(height: compact ? 6 : AppSpacing.sm),
          if (sets.isNotEmpty) _buildHeader(context, compact: compact),
          if (sets.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Text(
                'Sin series',
                style: AppTypography.secondary.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            )
          else
            for (final set in sets)
              _buildDismissibleRow(
                context,
                set,
                ghost: _ghostFor(ghosts, set.setNumber),
                ghostStatus: ghostStatus,
                compact: compact,
                canDelete: sets.length > 1,
              ),
          if (restSet != null)
            ValueListenableBuilder<int>(
              valueListenable: nowMs,
              builder: (context, currentMs, _) => RestTimerBar(
                exerciseId: exercise.exerciseId,
                set: restSet!,
                nowMs: currentMs,
                onMinus30: () => onAdjustRest(restSet!.setNumber, -30),
                onPlus30: () => onAdjustRest(restSet!.setNumber, 30),
                onSkip: () => onSkipRest(restSet!.setNumber),
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: Key('workout_add_set_${exercise.exerciseId}'),
              onPressed: onAddSet,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.sky,
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(
                'Agregar serie',
                style: AppTypography.button.copyWith(color: AppColors.sky),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExerciseMenu() {
    return PopupMenuButton<String>(
      key: Key('workout_exercise_menu_${exercise.exerciseId}'),
      tooltip: 'Opciones del ejercicio',
      icon: const Icon(
        Icons.more_vert_rounded,
        size: 20,
        color: AppColors.textTertiary,
      ),
      iconSize: 20,
      padding: const EdgeInsets.all(12),
      onSelected: (value) {
        switch (value) {
          case 'replace':
            onReplaceExercise?.call();
          case 'delete':
            onDeleteExercise?.call();
          case 'reorder':
            onReorder?.call();
        }
      },
      itemBuilder: (context) => [
        if (onReplaceExercise != null)
          PopupMenuItem<String>(
            key: Key('workout_exercise_replace_${exercise.exerciseId}'),
            value: 'replace',
            child: const Row(
              children: [
                Icon(Icons.swap_horiz_rounded, size: 20),
                SizedBox(width: AppSpacing.xs),
                Flexible(child: Text('Reemplazar')),
              ],
            ),
          ),
        if (onReorder != null)
          PopupMenuItem<String>(
            key: Key('workout_exercise_reorder_${exercise.exerciseId}'),
            value: 'reorder',
            child: const Row(
              children: [
                Icon(Icons.drag_indicator_rounded, size: 20),
                SizedBox(width: AppSpacing.xs),
                Flexible(child: Text('Ordenar')),
              ],
            ),
          ),
        if (onDeleteExercise != null)
          PopupMenuItem<String>(
            key: Key('workout_exercise_delete_${exercise.exerciseId}'),
            value: 'delete',
            child: const Row(
              children: [
                Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: AppColors.error,
                ),
                SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    'Eliminar',
                    style: TextStyle(color: AppColors.error),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, {required bool compact}) {
    if (compact) {
      return Container(
        height: 22,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: WorkoutSetColumns.compactNumber,
              child: const _HeaderText('SERIE', center: true, compact: true),
            ),
            const SizedBox(width: WorkoutSetColumns.compactGap),
            const Expanded(
              flex: WorkoutSetColumns.compactAnteriorFlex,
              child: _HeaderText('ANTERIOR', compact: true),
            ),
            const SizedBox(width: WorkoutSetColumns.compactGap),
            Expanded(
              flex: WorkoutSetColumns.compactWeightFlex,
              child: _HeaderText(
                'PESO (${unit.label})',
                center: true,
                compact: true,
              ),
            ),
            const SizedBox(width: WorkoutSetColumns.compactGap),
            const Expanded(
              flex: WorkoutSetColumns.compactRepsFlex,
              child: _HeaderText('REPS', center: true, compact: true),
            ),
            const SizedBox(width: WorkoutSetColumns.compactGap),
            const Expanded(
              flex: WorkoutSetColumns.compactRirFlex,
              child: _HeaderText('RIR', center: true, compact: true),
            ),
            const SizedBox(width: WorkoutSetColumns.compactGap),
            const SizedBox(
              width: WorkoutSetColumns.compactCheck,
              child: _HeaderText('LISTO', center: true, compact: true),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 32,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          _headerCell('SERIE', WorkoutSetColumns.number, center: true),
          const Expanded(child: _HeaderText('ANTERIOR')),
          const SizedBox(width: WorkoutSetColumns.gap),
          _headerCell(
            'PESO (${unit.label})',
            WorkoutSetColumns.weight,
            center: true,
          ),
          const SizedBox(width: WorkoutSetColumns.gap),
          _headerCell('REPS', WorkoutSetColumns.reps, center: true),
          const SizedBox(width: WorkoutSetColumns.gap),
          _headerCell('RIR', WorkoutSetColumns.rir, center: true),
          const SizedBox(width: WorkoutSetColumns.gap),
          _headerCell('LISTO', WorkoutSetColumns.check, center: true),
        ],
      ),
    );
  }

  Widget _headerCell(String label, double width, {bool center = false}) {
    return SizedBox(
      width: width,
      child: _HeaderText(label, center: center),
    );
  }

  Widget _buildDismissibleRow(
    BuildContext context,
    ActiveSet set, {
    required GhostSet? ghost,
    required GhostLoadStatus ghostStatus,
    required bool compact,
    required bool canDelete,
  }) {
    final clientSetId = set.clientSetId;

    return Dismissible(
      key: ValueKey(clientSetId ?? '${exercise.exerciseId}_${set.setNumber}'),
      direction: DismissDirection.endToStart,
      dismissThresholds: const {DismissDirection.endToStart: 0.35},
      background: _deleteBackground(),
      confirmDismiss: (_) async {
        if (clientSetId == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No se pudo identificar la serie')),
          );
          return false;
        }
        if (!canDelete) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Debe quedar al menos una serie')),
          );
          return false;
        }
        return true;
      },
      onDismissed: (_) async {
        final id = clientSetId;
        if (id == null) {
          return;
        }
        final removed = await onDeleteSet(id);
        if (!removed && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No se pudo eliminar la serie')),
          );
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPressStart: (details) => _showDeleteMenu(
          context,
          details.globalPosition,
          clientSetId,
          canDelete: canDelete,
        ),
        child: WorkoutSetRow(
          exerciseId: exercise.exerciseId,
          set: set,
          ghost: ghost,
          ghostStatus: ghostStatus,
          unit: unit,
          compact: compact,
          onChanged: onUpdate,
          onToggle: (completed) => onToggle(set.setNumber, completed),
        ),
      ),
    );
  }

  Widget _deleteBackground() {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: AppSpacing.md),
      color: AppColors.error.withValues(alpha: 0.16),
      child: const Icon(
        Icons.delete_outline_rounded,
        color: AppColors.error,
        size: 22,
      ),
    );
  }

  Future<void> _showDeleteMenu(
    BuildContext context,
    Offset globalPosition,
    String? clientSetId, {
    required bool canDelete,
  }) async {
    if (!canDelete) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debe quedar al menos una serie')),
      );
      return;
    }
    if (clientSetId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo identificar la serie')),
      );
      return;
    }

    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final position = RelativeRect.fromRect(
      Rect.fromPoints(globalPosition, globalPosition),
      Offset.zero & overlay.size,
    );

    final action = await showMenu<String>(
      context: context,
      position: position,
      items: [
        PopupMenuItem<String>(
          key: Key('workout_delete_${exercise.exerciseId}_$clientSetId'),
          value: 'delete',
          child: const Row(
            children: [
              Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: AppColors.error,
              ),
              SizedBox(width: AppSpacing.xs),
              Text('Eliminar'),
            ],
          ),
        ),
      ],
    );

    if (action == 'delete' && context.mounted) {
      final removed = await onDeleteSet(clientSetId);
      if (!removed && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo eliminar la serie')),
        );
      }
    }
  }

  GhostSet? _ghostFor(List<GhostSet> ghosts, int setNumber) {
    for (final ghost in ghosts) {
      if (ghost.setNumber == setNumber) {
        return ghost;
      }
    }
    return null;
  }

  String _setsLabel(int count) => count == 1 ? '1 serie' : '$count series';
}

class _HeaderText extends StatelessWidget {
  const _HeaderText(this.label, {this.center = false, this.compact = false});

  final String label;
  final bool center;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: center ? TextAlign.center : TextAlign.left,
      style: AppTypography.label.copyWith(
        fontSize: compact ? 9 : null,
        color: AppColors.textSecondary,
        letterSpacing: compact ? 0.4 : 0.8,
      ),
    );
  }
}
