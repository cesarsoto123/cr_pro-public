import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/design/app_colors.dart';
import '../../../../app/design/app_spacing.dart';
import '../../../../app/design/app_typography.dart';
import '../../../../core/utils/weight_converter.dart';
import '../../../auth/domain/weight_unit.dart';
import '../../domain/workout_models.dart';

/// How the previous-session (ghost) data for an exercise is loading.
enum GhostLoadStatus { loading, loaded, error }

/// Column widths shared by the exercise header and the set rows.
abstract final class WorkoutSetColumns {
  static const double number = 44;
  static const double weight = 92;
  static const double reps = 72;
  static const double rir = 64;
  static const double check = 48;
  static const double gap = 8;

  // Compact phone table: fixed set number and check, flexible fields.
  static const double compactNumber = 36;
  static const double compactGap = 4;
  static const double compactCheck = 44;
  static const int compactAnteriorFlex = 3;
  static const int compactWeightFlex = 3;
  static const int compactRepsFlex = 2;
  static const int compactRirFlex = 2;
}

/// A single editable set row.
///
/// Wide layouts and compact phone layouts both render one line aligned with
/// the table header. Compact uses narrower flexible columns so a 320 dp screen
/// keeps usable targets.
class WorkoutSetRow extends StatefulWidget {
  const WorkoutSetRow({
    super.key,
    required this.exerciseId,
    required this.set,
    required this.ghost,
    required this.unit,
    required this.compact,
    required this.onChanged,
    required this.onToggle,
    this.ghostStatus = GhostLoadStatus.loaded,
  });

  final String exerciseId;
  final ActiveSet set;
  final GhostSet? ghost;
  final GhostLoadStatus ghostStatus;
  final WeightUnit unit;
  final bool compact;
  final ValueChanged<ActiveSet> onChanged;
  final ValueChanged<bool> onToggle;

  @override
  State<WorkoutSetRow> createState() => _WorkoutSetRowState();
}

class _WorkoutSetRowState extends State<WorkoutSetRow> {
  late final TextEditingController _weightController;
  late final TextEditingController _repsController;
  late final TextEditingController _rirController;
  late final FocusNode _weightFocus;
  late final FocusNode _repsFocus;
  late final FocusNode _rirFocus;

  String get _baseKey => '${widget.exerciseId}_${widget.set.setNumber}';

  bool get _canComplete => (widget.set.reps ?? 0) > 0;

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(text: _formatWeight);
    _repsController = TextEditingController(
      text: widget.set.reps?.toString() ?? '',
    );
    _rirController = TextEditingController(
      text: widget.set.rir?.toString() ?? '',
    );
    _weightFocus = FocusNode();
    _repsFocus = FocusNode();
    _rirFocus = FocusNode();
  }

  @override
  void didUpdateWidget(covariant WorkoutSetRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    final unitChanged = oldWidget.unit != widget.unit;
    if (oldWidget.set == widget.set && oldWidget.unit == widget.unit) {
      return;
    }

    _syncText(
      _weightController,
      _weightFocus,
      _formatWeight,
      force: unitChanged,
    );
    _syncText(_repsController, _repsFocus, widget.set.reps?.toString() ?? '');
    _syncText(_rirController, _rirFocus, widget.set.rir?.toString() ?? '');
  }

  @override
  void dispose() {
    _weightController.dispose();
    _repsController.dispose();
    _rirController.dispose();
    _weightFocus.dispose();
    _repsFocus.dispose();
    _rirFocus.dispose();
    super.dispose();
  }

  void _syncText(
    TextEditingController controller,
    FocusNode focusNode,
    String value, {
    bool force = false,
  }) {
    if (!force && (focusNode.hasFocus || controller.text == value)) {
      return;
    }
    controller.text = value;
  }

  String get _formatWeight {
    final kg = widget.set.weightKg;
    if (kg == null) {
      return '';
    }
    final value = widget.unit == WeightUnit.kg
        ? WeightConverter.roundKg(kg)
        : WeightConverter.kgToLb(kg);
    return WeightConverter.format(value);
  }

  String get _ghostValue {
    switch (widget.ghostStatus) {
      case GhostLoadStatus.loading:
        return '…';
      case GhostLoadStatus.error:
        return '—';
      case GhostLoadStatus.loaded:
        break;
    }

    final ghost = widget.ghost;
    if (ghost == null) {
      return '—';
    }
    return _formattedGhost(ghost, spaced: true);
  }

  String get _ghostValueCompact {
    switch (widget.ghostStatus) {
      case GhostLoadStatus.loading:
        return '…';
      case GhostLoadStatus.error:
        return '—';
      case GhostLoadStatus.loaded:
        break;
    }

    final ghost = widget.ghost;
    if (ghost == null) {
      return '—';
    }
    return _formattedGhost(ghost, spaced: false);
  }

  String _formattedGhost(GhostSet ghost, {required bool spaced}) {
    final value = widget.unit == WeightUnit.kg
        ? WeightConverter.roundKg(ghost.weightKg)
        : WeightConverter.kgToLb(ghost.weightKg);
    final weight = WeightConverter.format(value);
    final base = spaced
        ? '$weight ${widget.unit.label} × ${ghost.reps}'
        : '$weight${widget.unit.label}×${ghost.reps}';
    final rir = ghost.rir;
    return rir == null ? base : '$base${_superscript(rir)}';
  }

  String get _ghostSemantics {
    switch (widget.ghostStatus) {
      case GhostLoadStatus.loading:
        return 'Cargando registro anterior';
      case GhostLoadStatus.error:
        return 'Sin registro anterior';
      case GhostLoadStatus.loaded:
        break;
    }

    final ghost = widget.ghost;
    if (ghost == null) {
      return 'Sin registro anterior';
    }
    final value = widget.unit == WeightUnit.kg
        ? WeightConverter.roundKg(ghost.weightKg)
        : WeightConverter.kgToLb(ghost.weightKg);
    final rir = ghost.rir == null ? '' : ', RIR ${ghost.rir}';
    return 'Anterior: ${WeightConverter.format(value)} ${widget.unit.label} '
        'por ${ghost.reps} repeticiones$rir';
  }

  @override
  Widget build(BuildContext context) {
    final completed = widget.set.completed;
    final content = widget.compact ? _buildCompact() : _buildWide();

    return Container(
      key: Key('workout_set_$_baseKey'),
      padding: EdgeInsets.symmetric(vertical: widget.compact ? 4 : 8),
      decoration: BoxDecoration(
        color: completed
            ? AppColors.reps.withValues(alpha: 0.05)
            : Colors.transparent,
        border: const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: content,
    );
  }

  Widget _buildWide() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: WorkoutSetColumns.number,
          child: Text(
            '${widget.set.setNumber}',
            key: Key('workout_set_label_$_baseKey'),
            textAlign: TextAlign.center,
            style: AppTypography.numeral.copyWith(
              fontSize: 16,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(child: _ghostText()),
        const SizedBox(width: WorkoutSetColumns.gap),
        SizedBox(
          width: WorkoutSetColumns.weight,
          child: _numberField(
            key: Key('workout_weight_$_baseKey'),
            label: 'Peso',
            semanticsLabel: 'Peso de la serie ${widget.set.setNumber}',
            controller: _weightController,
            focusNode: _weightFocus,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: _onWeightChanged,
          ),
        ),
        const SizedBox(width: WorkoutSetColumns.gap),
        SizedBox(
          width: WorkoutSetColumns.reps,
          child: _numberField(
            key: Key('workout_reps_$_baseKey'),
            label: 'Reps',
            semanticsLabel: 'Repeticiones de la serie ${widget.set.setNumber}',
            controller: _repsController,
            focusNode: _repsFocus,
            keyboardType: TextInputType.number,
            onChanged: _onRepsChanged,
          ),
        ),
        const SizedBox(width: WorkoutSetColumns.gap),
        SizedBox(
          width: WorkoutSetColumns.rir,
          child: _numberField(
            key: Key('workout_rir_$_baseKey'),
            label: 'RIR',
            semanticsLabel: 'RIR de la serie ${widget.set.setNumber}',
            controller: _rirController,
            focusNode: _rirFocus,
            keyboardType: TextInputType.number,
            onChanged: _onRirChanged,
          ),
        ),
        const SizedBox(width: WorkoutSetColumns.gap),
        _checkButton(),
      ],
    );
  }

  Widget _buildCompact() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: WorkoutSetColumns.compactNumber,
          child: Semantics(
            label: 'Serie ${widget.set.setNumber}',
            excludeSemantics: true,
            child: Text(
              '${widget.set.setNumber}',
              key: Key('workout_set_label_$_baseKey'),
              textAlign: TextAlign.center,
              style: AppTypography.numeral.copyWith(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
        const SizedBox(width: WorkoutSetColumns.compactGap),
        Expanded(
          flex: WorkoutSetColumns.compactAnteriorFlex,
          child: _ghostText(compact: true),
        ),
        const SizedBox(width: WorkoutSetColumns.compactGap),
        Expanded(
          flex: WorkoutSetColumns.compactWeightFlex,
          child: _numberField(
            key: Key('workout_weight_$_baseKey'),
            label: 'Peso',
            semanticsLabel: 'Peso de la serie ${widget.set.setNumber}',
            controller: _weightController,
            focusNode: _weightFocus,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: _onWeightChanged,
          ),
        ),
        const SizedBox(width: WorkoutSetColumns.compactGap),
        Expanded(
          flex: WorkoutSetColumns.compactRepsFlex,
          child: _numberField(
            key: Key('workout_reps_$_baseKey'),
            label: 'Reps',
            semanticsLabel: 'Repeticiones de la serie ${widget.set.setNumber}',
            controller: _repsController,
            focusNode: _repsFocus,
            keyboardType: TextInputType.number,
            onChanged: _onRepsChanged,
          ),
        ),
        const SizedBox(width: WorkoutSetColumns.compactGap),
        Expanded(
          flex: WorkoutSetColumns.compactRirFlex,
          child: _numberField(
            key: Key('workout_rir_$_baseKey'),
            label: 'RIR',
            semanticsLabel: 'RIR de la serie ${widget.set.setNumber}',
            controller: _rirController,
            focusNode: _rirFocus,
            keyboardType: TextInputType.number,
            onChanged: _onRirChanged,
          ),
        ),
        const SizedBox(width: WorkoutSetColumns.compactGap),
        _checkButton(),
      ],
    );
  }

  Widget _ghostText({bool compact = false}) {
    return Semantics(
      label: _ghostSemantics,
      excludeSemantics: true,
      child: Text(
        compact ? _ghostValueCompact : _ghostValue,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.left,
        style: AppTypography.caption.copyWith(
          fontSize: compact ? 10 : 12,
          color: AppColors.textSecondary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  Widget _numberField({
    required Key key,
    required String label,
    required String semanticsLabel,
    required TextEditingController controller,
    required FocusNode focusNode,
    required TextInputType keyboardType,
    required ValueChanged<String> onChanged,
    String? suffix,
  }) {
    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        borderSide: BorderSide(color: color, width: width),
      );
    }

    final field = TextField(
      key: key,
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textAlign: TextAlign.center,
      textAlignVertical: TextAlignVertical.center,
      cursorColor: AppColors.sky,
      style: AppTypography.numeral.copyWith(
        fontSize: widget.compact ? 14 : 16,
        color: AppColors.text,
      ),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 4 : 6,
          vertical: widget.compact ? 8 : 11,
        ),
        suffixText: suffix,
        suffixStyle: AppTypography.caption.copyWith(
          color: AppColors.textSecondary,
        ),
        border: border(AppColors.border),
        enabledBorder: border(AppColors.border),
        focusedBorder: border(AppColors.sky, 1.5),
      ),
      onChanged: onChanged,
    );

    return Semantics(
      label: semanticsLabel,
      textField: true,
      child: widget.compact ? SizedBox(height: 44, child: field) : field,
    );
  }

  Widget _checkButton() {
    final completed = widget.set.completed;
    final number = widget.set.setNumber;
    final size = widget.compact
        ? WorkoutSetColumns.compactCheck
        : WorkoutSetColumns.check;

    return Semantics(
      button: true,
      label: completed ? 'Serie $number completada' : 'Completar serie $number',
      onTap: _canComplete ? _toggleCompleted : null,
      excludeSemantics: true,
      child: IconButton(
        key: Key('workout_done_$_baseKey'),
        onPressed: _canComplete ? _toggleCompleted : null,
        tooltip: completed
            ? 'Serie $number completada'
            : 'Completar serie $number',
        style: IconButton.styleFrom(
          fixedSize: Size(size, size),
          minimumSize: Size(size, size),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          backgroundColor: completed ? AppColors.sky : Colors.transparent,
          foregroundColor: completed
              ? const Color(0xFF06101A)
              : AppColors.textSecondary,
          disabledBackgroundColor: Colors.transparent,
          disabledForegroundColor: AppColors.textTertiary,
          side: BorderSide(
            color: completed ? AppColors.sky : AppColors.borderStrong,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
        ),
        icon: const Icon(Icons.check_rounded, size: 20),
      ),
    );
  }

  void _toggleCompleted() {
    final completed = widget.set.completed;
    if (!completed) {
      HapticFeedback.lightImpact();
    }
    widget.onToggle(!completed);
  }

  void _onWeightChanged(String value) {
    final parsed = double.tryParse(value.trim().replaceAll(',', '.'));
    final kg = parsed == null
        ? null
        : (widget.unit == WeightUnit.kg
              ? WeightConverter.roundKg(parsed)
              : WeightConverter.lbToKg(parsed));
    widget.onChanged(widget.set.copyWith(weightKg: kg));
  }

  void _onRepsChanged(String value) {
    final text = value.trim();
    widget.onChanged(
      widget.set.copyWith(reps: text.isEmpty ? null : int.tryParse(text)),
    );
  }

  void _onRirChanged(String value) {
    final text = value.trim();
    widget.onChanged(
      widget.set.copyWith(rir: text.isEmpty ? null : int.tryParse(text)),
    );
  }

  String _superscript(int value) {
    const digits = ['⁰', '¹', '²', '³', '⁴', '⁵', '⁶', '⁷', '⁸', '⁹'];
    return '$value'.split('').map((char) {
      if (char == '-') {
        return '⁻';
      }
      final digit = int.tryParse(char);
      return digit == null ? char : digits[digit];
    }).join();
  }
}
