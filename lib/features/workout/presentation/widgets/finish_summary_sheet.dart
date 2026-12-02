import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/design/app_colors.dart';
import '../../../../app/design/app_motion.dart';
import '../../../../app/design/app_spacing.dart';
import '../../../../app/design/app_typography.dart';
import '../../../../core/result/result.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/utils/weight_converter.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_delta_chip.dart';
import '../../../../core/widgets/app_section_header.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../auth/domain/weight_unit.dart';
import '../../data/exercise_bests_providers.dart';
import '../../data/workout_providers.dart';
import '../../domain/exercise_best.dart';
import '../../domain/finish_models.dart';
import '../../domain/session_improvements.dart';
import '../../domain/session_prs.dart';
import '../../domain/workout_models.dart';

/// Summary shown before saving a workout.
///
/// The workout itself is always saved to history; the local choice only
/// resolves what happens to the template. Records are loaded independently
/// from the improvements so a new set can still be celebrated as a record.
class FinishSummarySheet extends ConsumerStatefulWidget {
  const FinishSummarySheet({
    super.key,
    required this.session,
    required this.unit,
    required this.hasStructuralChanges,
    required this.onSave,
    this.templateWarning,
    this.templateUnavailable = false,
  });

  final ActiveSession session;
  final WeightUnit unit;
  final bool hasStructuralChanges;
  final String? templateWarning;

  /// True when the source template could not be loaded (usually deleted while
  /// the session was open). The session is then saved history-only.
  final bool templateUnavailable;
  final Future<Result<FinishResult>> Function(
    FinishChoice choice,
    String? templateTitle,
  )
  onSave;

  @override
  ConsumerState<FinishSummarySheet> createState() => _FinishSummarySheetState();
}

class _FinishSummarySheetState extends ConsumerState<FinishSummarySheet> {
  late FinishChoice _choice;
  late final TextEditingController _titleController;

  bool _saving = false;
  String? _error;
  bool _loadingGhosts = true;
  int _ghostsFailed = 0;
  bool _recordHapticSent = false;
  Map<String, List<GhostSet>> _ghosts = const {};

  bool get _isTemplateSession => widget.session.routineId != null;

  String get _effectiveTemplateTitle {
    final text = _titleController.text.trim();
    return text.isEmpty ? widget.session.title : text;
  }

  @override
  void initState() {
    super.initState();
    _choice = _initialChoice();
    _titleController = TextEditingController(text: widget.session.title);
    _loadGhosts();
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  FinishChoice _initialChoice() {
    if (!_isTemplateSession || widget.templateUnavailable) {
      return FinishChoice.saveValues;
    }
    return widget.hasStructuralChanges
        ? FinishChoice.updateTemplateFull
        : FinishChoice.updateTemplateValues;
  }

  Future<void> _loadGhosts() async {
    final exerciseIds = widget.session.exercises
        .map((exercise) => exercise.exerciseId)
        .toSet()
        .toList();

    final ghosts = <String, List<GhostSet>>{};
    var ghostsFailed = 0;
    final ghostRepository = ref.read(ghostRepositoryProvider);

    final ghostResults = await Future.wait(
      exerciseIds.map((exerciseId) async {
        try {
          final result = await ghostRepository.fetchLastLogs(exerciseId);
          return switch (result) {
            Ok<List<GhostSet>>(value: final sets) => (
              id: exerciseId,
              sets: sets,
              failed: false,
            ),
            Failure<List<GhostSet>>() => (
              id: exerciseId,
              sets: const <GhostSet>[],
              failed: true,
            ),
          };
        } catch (_) {
          return (id: exerciseId, sets: const <GhostSet>[], failed: true);
        }
      }),
    );

    for (final result in ghostResults) {
      ghosts[result.id] = result.sets;
      if (result.failed) {
        ghostsFailed++;
      }
    }

    if (!mounted) {
      return;
    }

    setState(() {
      _loadingGhosts = false;
      _ghostsFailed = ghostsFailed;
      _ghosts = ghosts;
    });
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }

    final choice = _choice;
    final templateTitle = choice == FinishChoice.saveAsTemplate
        ? _effectiveTemplateTitle
        : null;

    setState(() {
      _saving = true;
      _error = null;
    });

    Result<FinishResult> result;
    try {
      result = await widget.onSave(choice, templateTitle);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = 'No se pudo guardar el entrenamiento. Intenta de nuevo.';
      });
      return;
    }

    if (!mounted) {
      return;
    }

    switch (result) {
      case Ok<FinishResult>(value: final value):
        Navigator.of(context).pop(value);
      case Failure<FinishResult>(error: final error):
        setState(() {
          _saving = false;
          _error = error.message;
        });
    }
  }

  void _discard() {
    if (_saving) {
      return;
    }
    Navigator.of(context).pop();
  }

  void _select(FinishChoice choice) {
    if (_saving || choice == _choice) {
      return;
    }
    setState(() {
      _choice = choice;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final exerciseIds = widget.session.exercises
        .map((exercise) => exercise.exerciseId)
        .toSet()
        .toList();
    final bestsAsync = ref.watch(
      exerciseBestsProvider(exerciseBestsKey(exerciseIds)),
    );
    final bests = <String, ExerciseBest>{
      for (final best in bestsAsync.value ?? const <ExerciseBest>[])
        best.exerciseId: best,
    };
    final waitingForBests = !bestsAsync.hasValue && !bestsAsync.hasError;
    final recordsUnavailable = bestsAsync.hasError && !bestsAsync.hasValue;
    final improvements = _loadingGhosts
        ? const <SessionImprovement>[]
        : SessionImprovementsCalculator.calculate(
            session: widget.session,
            ghosts: _ghosts,
            bests: bests,
          );
    final records = bestsAsync.hasValue
        ? SessionPrsCalculator.calculate(session: widget.session, bests: bests)
        : const <SessionPr>[];
    _celebrateFirstRecord(records);

    final durationSeconds = widget.session.elapsedSecondsAt(
      DateTime.now().millisecondsSinceEpoch,
    );
    final completedSets = _completedSets;
    final trainedExercises = _trainedExercises;
    final date = DateTime.fromMillisecondsSinceEpoch(
      widget.session.startedAtMs,
    );

    return PopScope(
      canPop: !_saving,
      child: AppSheet(
        title: 'Tu sesión',
        actions: [
          if (_error != null) _ErrorBanner(message: _error!),
          AppPrimaryButton(
            key: const Key('finish_save'),
            label: 'Guardar entrenamiento',
            onPressed: _saving ? null : _save,
            loading: _saving,
          ),
          AppGhostButton(
            key: const Key('finish_discard'),
            label: 'Descartar',
            onPressed: _saving ? null : _discard,
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.session.title,
              style: AppTypography.title.copyWith(color: AppColors.text),
            ),
            const SizedBox(height: 2),
            Text(
              DateLabels.relativeDate(date),
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _Stat(
                      label: 'Duración',
                      value: DateLabels.duration(durationSeconds),
                    ),
                  ),
                  const _StatDivider(),
                  Expanded(
                    child: _Stat(label: 'Series', value: '$completedSets'),
                  ),
                  const _StatDivider(),
                  Expanded(
                    child: _Stat(
                      label: 'Ejercicios',
                      value: '$trainedExercises',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const AppSectionHeader(title: 'Mejoras de hoy'),
            const SizedBox(height: AppSpacing.xs),
            _buildImprovements(
              loading: _loadingGhosts,
              improvements: improvements,
              records: records,
              failedExercises: _ghostsFailed,
              totalExercises: exerciseIds.length,
            ),
            _buildRecords(
              loading: waitingForBests,
              unavailable: recordsUnavailable,
              records: records,
              improvements: improvements,
            ),
            const SizedBox(height: AppSpacing.md),
            const _HistoryNotice(),
            const SizedBox(height: AppSpacing.md),
            if (_isTemplateSession) ...[
              AppSectionHeader(
                title: widget.templateUnavailable
                    ? 'Plantilla no disponible'
                    : 'Plantilla',
              ),
              const SizedBox(height: AppSpacing.xs),
              if (widget.templateWarning != null) ...[
                _TemplateWarning(message: widget.templateWarning!),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (widget.templateUnavailable)
                _ChoiceTile(
                  key: const Key('finish_option_save_only'),
                  title: 'Guardar solo el entrenamiento',
                  description:
                      'La plantilla ya no está disponible. La sesión queda '
                      'solo en tu historial.',
                  selected: _choice == FinishChoice.saveValues,
                  onTap: _saving
                      ? null
                      : () => _select(FinishChoice.saveValues),
                )
              else ...[
                _ChoiceTile(
                  key: const Key('finish_option_full'),
                  title: 'Actualizar la plantilla completa',
                  description:
                      'La plantilla queda con los ejercicios y series de hoy.',
                  selected: _choice == FinishChoice.updateTemplateFull,
                  onTap: _saving
                      ? null
                      : () => _select(FinishChoice.updateTemplateFull),
                ),
                const SizedBox(height: AppSpacing.sm),
                _ChoiceTile(
                  key: const Key('finish_option_values'),
                  title: 'Actualizar solo los valores',
                  description:
                      'Mantiene la estructura y actualiza peso, reps y RIR de '
                      'lo que hiciste.',
                  selected: _choice == FinishChoice.updateTemplateValues,
                  onTap: _saving
                      ? null
                      : () => _select(FinishChoice.updateTemplateValues),
                ),
                if (!widget.hasStructuralChanges &&
                    widget.templateWarning == null &&
                    _allSetsCompleted) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Ambas opciones dejan la plantilla igual. Recomendamos '
                    'actualizar solo los valores.',
                    key: const Key('finish_template_equal_helper'),
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ] else ...[
              const AppSectionHeader(title: 'Guardar como'),
              const SizedBox(height: AppSpacing.xs),
              _ChoiceTile(
                key: const Key('finish_option_new_template'),
                title: 'Guardar como plantilla nueva',
                description: 'Crea una plantilla con lo que hiciste hoy.',
                selected: _choice == FinishChoice.saveAsTemplate,
                onTap: _saving
                    ? null
                    : () => _select(FinishChoice.saveAsTemplate),
              ),
              if (_choice == FinishChoice.saveAsTemplate) ...[
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  key: const Key('finish_template_title'),
                  controller: _titleController,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Título de la plantilla',
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              _ChoiceTile(
                key: const Key('finish_option_save_only'),
                title: 'Guardar solo el entrenamiento',
                description: 'El entrenamiento queda solo en tu historial.',
                selected: _choice == FinishChoice.saveValues,
                onTap: _saving ? null : () => _select(FinishChoice.saveValues),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Celebrates the first record with one medium haptic per sheet.
  ///
  /// The value always stays visible: reduced motion only changes how it enters,
  /// never whether the record is shown.
  void _celebrateFirstRecord(List<SessionPr> records) {
    if (_recordHapticSent || records.isEmpty) {
      return;
    }

    _recordHapticSent = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      HapticFeedback.mediumImpact();
    });
  }

  bool get _allSetsCompleted {
    var hasSet = false;
    for (final exercise in widget.session.exercises) {
      for (final set in exercise.sets) {
        hasSet = true;
        if (!set.completed) {
          return false;
        }
      }
    }
    return hasSet;
  }

  Widget _buildImprovements({
    required bool loading,
    required List<SessionImprovement> improvements,
    required List<SessionPr> records,
    required int failedExercises,
    required int totalExercises,
  }) {
    if (loading) {
      return AppCard(
        key: const Key('finish_improvements_loading'),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Calculando mejoras…',
                style: AppTypography.secondary.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final someFailed = failedExercises > 0;
    final allFailed = totalExercises > 0 && failedExercises >= totalExercises;
    final unavailableText = allFailed
        ? 'No pudimos cargar las comparaciones de la sesión anterior.'
        : 'No pudimos cargar todas las comparaciones de la sesión anterior.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (improvements.isEmpty)
          AppCard(
            key: someFailed
                ? const Key('finish_comparisons_unavailable')
                : null,
            child: Text(
              someFailed
                  ? unavailableText
                  : 'Sin mejoras hoy. La sesión cuenta igual.',
              style: AppTypography.secondary.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          )
        else ...[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < improvements.length; index++) ...[
                  if (index > 0) const Divider(height: AppSpacing.lg),
                  _ImprovementRow(
                    improvement: improvements[index],
                    unit: widget.unit,
                    isRecord: records.any(
                      (record) =>
                          record.exerciseId == improvements[index].exerciseId &&
                          record.setNumber == improvements[index].setNumber,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (someFailed) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              key: const Key('finish_partial_comparisons_note'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'No pudimos cargar todas las comparaciones de la sesión '
                    'anterior.',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildRecords({
    required bool loading,
    required bool unavailable,
    required List<SessionPr> records,
    required List<SessionImprovement> improvements,
  }) {
    if (loading) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.md),
        child: AppCard(
          key: const Key('finish_records_loading'),
          child: Row(
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Calculando récords…',
                  style: AppTypography.secondary.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (unavailable) {
      return const Padding(
        padding: EdgeInsets.only(top: AppSpacing.xs),
        child: _RecordsNote(),
      );
    }

    final extraRecords = records
        .where((record) => !_isRecordedImprovement(record, improvements))
        .toList();
    if (extraRecords.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.lg),
        const AppSectionHeader(title: 'Récords de hoy'),
        const SizedBox(height: AppSpacing.xs),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < extraRecords.length; index++) ...[
                if (index > 0) const Divider(height: AppSpacing.lg),
                _ExtraRecordRow(record: extraRecords[index], unit: widget.unit),
              ],
            ],
          ),
        ),
      ],
    );
  }

  int get _completedSets {
    var count = 0;
    for (final exercise in widget.session.exercises) {
      for (final set in exercise.sets) {
        if (set.completed && set.reps != null && set.reps! > 0) {
          count++;
        }
      }
    }
    return count;
  }

  int get _trainedExercises {
    return widget.session.exercises
        .where(
          (exercise) => exercise.sets.any(
            (set) => set.completed && set.reps != null && set.reps! > 0,
          ),
        )
        .length;
  }

  bool _isRecordedImprovement(
    SessionPr record,
    List<SessionImprovement> improvements,
  ) {
    return improvements.any(
      (improvement) =>
          improvement.exerciseId == record.exerciseId &&
          improvement.setNumber == record.setNumber,
    );
  }
}

class _TemplateWarning extends StatelessWidget {
  const _TemplateWarning({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('finish_template_warning'),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: AppColors.warning,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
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
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: AppTypography.stat.copyWith(
              fontSize: 24,
              color: AppColors.text,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 2,
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 36,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      color: AppColors.border,
    );
  }
}

class _ImprovementRow extends StatelessWidget {
  const _ImprovementRow({
    required this.improvement,
    required this.unit,
    required this.isRecord,
  });

  final SessionImprovement improvement;
  final WeightUnit unit;
  final bool isRecord;

  String _formatWeight(double kg) {
    final value = unit == WeightUnit.kg
        ? WeightConverter.roundKg(kg)
        : WeightConverter.kgToLb(kg);
    return WeightConverter.format(value);
  }

  String _formatWeightDelta(double deltaKg) {
    final value = unit == WeightUnit.kg
        ? WeightConverter.roundKg(deltaKg)
        : WeightConverter.kgToLb(deltaKg);
    return '${WeightConverter.format(value)} ${unit.label}';
  }

  @override
  Widget build(BuildContext context) {
    final chips = <Widget>[
      if (isRecord) const _RecordBadge(),
      if (improvement.deltaWeightKg > 0)
        DeltaChip(
          label: '+${_formatWeightDelta(improvement.deltaWeightKg)}',
          kind: DeltaKind.weight,
        ),
      if (improvement.deltaReps > 0)
        DeltaChip(
          label: '+${improvement.deltaReps} reps',
          kind: DeltaKind.reps,
        ),
    ];

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                improvement.exerciseName,
                style: AppTypography.title.copyWith(
                  fontSize: 16,
                  color: AppColors.text,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              'Serie ${improvement.setNumber}',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${_formatWeight(improvement.previousWeightKg)} ${unit.label} × '
          '${improvement.previousReps}  →  '
          '${_formatWeight(improvement.weightKg)} ${unit.label} × '
          '${improvement.reps}',
          style: AppTypography.secondary.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        if (chips.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: chips,
          ),
        ],
      ],
    );

    if (!isRecord) {
      return content;
    }

    return Container(
      key: Key(
        'finish_record_band_${improvement.exerciseId}_'
        '${improvement.setNumber}',
      ),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.record.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: AppColors.record.withValues(alpha: 0.24)),
      ),
      child: content,
    );
  }
}

class _ExtraRecordRow extends StatelessWidget {
  const _ExtraRecordRow({required this.record, required this.unit});

  final SessionPr record;
  final WeightUnit unit;

  String _formatWeight(double kg) {
    final value = unit == WeightUnit.kg
        ? WeightConverter.roundKg(kg)
        : WeightConverter.kgToLb(kg);
    return WeightConverter.format(value);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                record.exerciseName,
                style: AppTypography.title.copyWith(
                  fontSize: 16,
                  color: AppColors.text,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            const _RecordBadge(),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Serie ${record.setNumber} · '
          '${_formatWeight(record.weightKg)} ${unit.label} × ${record.reps}',
          style: AppTypography.secondary.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _RecordBadge extends StatelessWidget {
  const _RecordBadge();

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.88, end: 1),
      duration: reduceMotion ? Duration.zero : AppMotion.emphasized,
      curve: AppMotion.enter,
      builder: (context, scale, child) {
        return Transform.scale(scale: scale, child: child);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.record.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(color: AppColors.record.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bolt_rounded, size: 12, color: AppColors.record),
            const SizedBox(width: 4),
            Text(
              'RÉCORD',
              style: AppTypography.label.copyWith(
                fontSize: 10,
                letterSpacing: 0.6,
                color: AppColors.record,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    super.key,
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String description;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      child: Material(
        color: selected ? AppColors.surfaceHigh : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          side: BorderSide(
            color: selected
                ? AppColors.sky.withValues(alpha: 0.55)
                : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  size: 22,
                  color: selected ? AppColors.sky : AppColors.textTertiary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.secondary.copyWith(
                          color: AppColors.text,
                          fontWeight: FontWeight.w600,
                          fontVariations: const [FontVariation('wght', 600)],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        description,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryNotice extends StatelessWidget {
  const _HistoryNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.history_rounded, size: 18, color: AppColors.sky),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              'El entrenamiento se guarda siempre en tu historial.',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecordsNote extends StatelessWidget {
  const _RecordsNote();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.info_outline_rounded,
          size: 16,
          color: AppColors.warning,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Los récords se confirman al guardar',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        key: const Key('finish_error'),
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadii.control),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 18,
              color: AppColors.error,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                message,
                style: AppTypography.caption.copyWith(color: AppColors.error),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
