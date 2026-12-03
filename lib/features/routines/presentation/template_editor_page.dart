import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_colors.dart';
import '../../../app/design/app_spacing.dart';
import '../../../app/design/app_typography.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/weight_converter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/error_view.dart';
import '../../auth/domain/weight_unit.dart';
import '../../auth/presentation/session_controller.dart';
import '../../exercises/presentation/exercise_picker_sheet.dart';
import '../data/routine_providers.dart';
import '../domain/routine_exercise.dart';
import '../domain/routine_target_set.dart';
import '../domain/routine_template.dart';
import '../domain/routine_validators.dart';
import 'template_list_controller.dart';

class TemplateEditorPage extends ConsumerStatefulWidget {
  const TemplateEditorPage({super.key, this.templateId});

  final String? templateId;

  @override
  ConsumerState<TemplateEditorPage> createState() => _TemplateEditorPageState();
}

class _TemplateEditorPageState extends ConsumerState<TemplateEditorPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();

  List<RoutineExercise> _exercises = [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _loadError;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    if (widget.templateId != null) {
      _isLoading = true;
      _loadTemplate();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _loadTemplate() async {
    final id = widget.templateId;
    if (id == null) {
      return;
    }

    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    final result = await ref.read(routineRepositoryProvider).fetchTemplate(id);

    if (!mounted) {
      return;
    }

    switch (result) {
      case Ok<RoutineTemplate>(value: final template):
        setState(() {
          _isLoading = false;
          _titleController.text = template.title;
          _exercises = template.exercises;
        });
      case Failure<RoutineTemplate>(error: final error):
        setState(() {
          _isLoading = false;
          _loadError = error.message;
        });
    }
  }

  Future<void> _addExercise() async {
    final selected = await showExercisePicker(
      context,
      excludedIds: _exercises.map((exercise) => exercise.exerciseId).toSet(),
    );

    if (selected == null || !mounted) {
      return;
    }

    setState(() {
      _exercises = [
        ..._exercises,
        RoutineExercise(
          exerciseId: selected.id,
          exerciseName: selected.name,
          sortOrder: _exercises.length + 1,
          sets: const [
            RoutineTargetSet(setNumber: 1, targetReps: 10, restSeconds: 90),
          ],
        ),
      ];
    });
  }

  void _removeExercise(int index) {
    setState(() {
      final items = [..._exercises]..removeAt(index);
      _exercises = [
        for (var i = 0; i < items.length; i++)
          items[i].copyWith(sortOrder: i + 1),
      ];
    });
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      final items = [..._exercises];
      final item = items.removeAt(oldIndex);
      items.insert(newIndex, item);
      _exercises = [
        for (var i = 0; i < items.length; i++)
          items[i].copyWith(sortOrder: i + 1),
      ];
    });
  }

  void _addSet(int exerciseIndex) {
    final exercise = _exercises[exerciseIndex];
    final lastSet = exercise.sets.isEmpty ? null : exercise.sets.last;

    final newSet = RoutineTargetSet(
      setNumber: exercise.sets.length + 1,
      targetWeightKg: lastSet?.targetWeightKg,
      targetReps: lastSet?.targetReps ?? 10,
      targetRir: lastSet?.targetRir,
      restSeconds: lastSet?.restSeconds ?? 90,
    );

    _replaceExercise(
      exerciseIndex,
      exercise.copyWith(sets: [...exercise.sets, newSet]),
    );
  }

  void _removeSet(int exerciseIndex, int setIndex) {
    final exercise = _exercises[exerciseIndex];
    if (exercise.sets.length <= 1) {
      return;
    }

    final sets = [...exercise.sets]..removeAt(setIndex);
    final renumbered = [
      for (var i = 0; i < sets.length; i++) sets[i].copyWith(setNumber: i + 1),
    ];

    _replaceExercise(exerciseIndex, exercise.copyWith(sets: renumbered));
  }

  void _updateSet(
    int exerciseIndex,
    int setIndex,
    RoutineTargetSet Function(RoutineTargetSet) update,
  ) {
    final exercise = _exercises[exerciseIndex];
    final sets = [...exercise.sets];
    sets[setIndex] = update(sets[setIndex]);

    _exercises = [
      for (var i = 0; i < _exercises.length; i++)
        if (i == exerciseIndex)
          exercise.copyWith(sets: sets)
        else
          _exercises[i],
    ];
  }

  void _replaceExercise(int index, RoutineExercise updated) {
    setState(() {
      _exercises = [
        for (var i = 0; i < _exercises.length; i++)
          if (i == index) updated else _exercises[i],
      ];
    });
  }

  Future<void> _save() async {
    if (_isSaving) {
      return;
    }

    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    final draft = RoutineDraft(
      title: _titleController.text,
      exercises: _exercises,
    );
    final validationError = draft.validate();
    if (validationError != null) {
      setState(() => _saveError = validationError);
      return;
    }

    setState(() {
      _isSaving = true;
      _saveError = null;
    });

    final result = await ref
        .read(routineRepositoryProvider)
        .saveTemplate(
          templateId: widget.templateId,
          title: _titleController.text,
          exercises: _exercises,
        );

    if (!mounted) {
      return;
    }

    switch (result) {
      case Ok<String>():
        // Keep the save locked until navigation so a quick second tap cannot
        // create the same template twice.
        ref.invalidate(templateListProvider);
        await ref.read(templateListProvider.notifier).refreshHome();
        if (!mounted) {
          return;
        }
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/templates');
        }
      case Failure<String>(error: final error):
        setState(() {
          _isSaving = false;
          _saveError = error.message;
        });
    }
  }

  Future<void> _deleteTemplate() async {
    final templateId = widget.templateId;
    if (templateId == null) {
      return;
    }

    final title = _titleController.text.trim();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar plantilla'),
        content: Text(
          '¿Eliminar “${title.isEmpty ? 'esta plantilla' : title}”? '
          'Las sesiones históricas se conservarán.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final result = await ref
        .read(templateListProvider.notifier)
        .deleteTemplate(templateId);

    if (!mounted) {
      return;
    }

    switch (result) {
      case Ok<bool>():
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/home');
        }
      case Failure<bool>(error: final error):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.templateId == null
        ? 'Nueva plantilla'
        : 'Editar plantilla';

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ErrorView(message: _loadError!, onRetry: _loadTemplate),
      );
    }

    final unit =
        ref.watch(sessionProvider).profile?.preferredUnit ?? WeightUnit.kg;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (widget.templateId != null)
            IconButton(
              key: const Key('template_delete'),
              onPressed: _isSaving ? null : _deleteTemplate,
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Eliminar plantilla',
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: const Key('template_title'),
                    controller: _titleController,
                    textInputAction: TextInputAction.done,
                    style: AppTypography.body.copyWith(color: AppColors.text),
                    decoration: const InputDecoration(
                      labelText: 'Título de la plantilla',
                      prefixIcon: Icon(Icons.title),
                    ),
                    validator: RoutineValidators.title,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AppSecondaryButton(
                      key: const Key('template_add_exercise'),
                      onPressed: _isSaving ? null : _addExercise,
                      icon: Icons.add,
                      label: 'Agregar ejercicio',
                    ),
                  ),
                  if (_exercises.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Arrastra el asa de cada ejercicio para cambiar el '
                        'orden.',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: _exercises.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Text(
                          'Agrega al menos un ejercicio para crear la '
                          'plantilla.',
                          textAlign: TextAlign.center,
                          style: AppTypography.secondary.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                      buildDefaultDragHandles: false,
                      itemCount: _exercises.length,
                      onReorderItem: _onReorder,
                      itemBuilder: (context, index) {
                        final exercise = _exercises[index];
                        return _ExerciseEditorCard(
                          key: ValueKey(exercise.exerciseId),
                          index: index,
                          exercise: exercise,
                          unit: unit,
                          onRemoveExercise: () => _removeExercise(index),
                          onAddSet: () => _addSet(index),
                          onRemoveSet: (setIndex) =>
                              _removeSet(index, setIndex),
                          onSetChanged: (setIndex, update) =>
                              _updateSet(index, setIndex, update),
                        );
                      },
                    ),
            ),
            if (_saveError != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  _saveError!,
                  style: AppTypography.caption.copyWith(color: AppColors.error),
                ),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: AppPrimaryButton(
                  key: const Key('template_save'),
                  onPressed: _isSaving ? null : _save,
                  loading: _isSaving,
                  label: 'Guardar plantilla',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseEditorCard extends StatelessWidget {
  const _ExerciseEditorCard({
    super.key,
    required this.index,
    required this.exercise,
    required this.unit,
    required this.onRemoveExercise,
    required this.onAddSet,
    required this.onRemoveSet,
    required this.onSetChanged,
  });

  final int index;
  final RoutineExercise exercise;
  final WeightUnit unit;
  final VoidCallback onRemoveExercise;
  final VoidCallback onAddSet;
  final void Function(int setIndex) onRemoveSet;
  final void Function(
    int setIndex,
    RoutineTargetSet Function(RoutineTargetSet) update,
  )
  onSetChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Semantics(
                  label: 'Reordenar ${exercise.exerciseName}',
                  child: ReorderableDragStartListener(
                    key: Key('template_reorder_handle_${exercise.exerciseId}'),
                    index: index,
                    child: const SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(
                        Icons.drag_handle,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    exercise.exerciseName,
                    style: AppTypography.title.copyWith(
                      fontSize: 16,
                      color: AppColors.text,
                    ),
                  ),
                ),
                IconButton(
                  key: Key('remove_exercise_${exercise.exerciseId}'),
                  onPressed: onRemoveExercise,
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Quitar ejercicio',
                  color: AppColors.textTertiary,
                ),
              ],
            ),
            const SizedBox(height: 4),
            _SetHeader(unit: unit),
            for (var setIndex = 0; setIndex < exercise.sets.length; setIndex++)
              _SetRow(
                key: ValueKey(
                  '${exercise.exerciseId}_${exercise.sets[setIndex].setNumber}',
                ),
                exerciseId: exercise.exerciseId,
                set: exercise.sets[setIndex],
                unit: unit,
                canRemove: exercise.sets.length > 1,
                onChanged: (update) => onSetChanged(setIndex, update),
                onRemove: () => onRemoveSet(setIndex),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: Key('add_set_${exercise.exerciseId}'),
                onPressed: onAddSet,
                style: TextButton.styleFrom(foregroundColor: AppColors.sky),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Agregar serie'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SetHeader extends StatelessWidget {
  const _SetHeader({required this.unit});

  final WeightUnit unit;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.label.copyWith(
      fontSize: 10,
      letterSpacing: 0.4,
      color: AppColors.textTertiary,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 28, child: Text('#', style: style)),
          const SizedBox(width: 4),
          Expanded(flex: 3, child: Text('Peso (${unit.label})', style: style)),
          const SizedBox(width: 4),
          Expanded(flex: 2, child: Text('Reps', style: style)),
          const SizedBox(width: 4),
          Expanded(flex: 2, child: Text('RIR', style: style)),
          const SizedBox(width: 4),
          Expanded(flex: 2, child: Text('Descanso', style: style)),
          const SizedBox(width: 40),
        ],
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({
    super.key,
    required this.exerciseId,
    required this.set,
    required this.unit,
    required this.canRemove,
    required this.onChanged,
    required this.onRemove,
  });

  final String exerciseId;
  final RoutineTargetSet set;
  final WeightUnit unit;
  final bool canRemove;
  final ValueChanged<RoutineTargetSet Function(RoutineTargetSet)> onChanged;
  final VoidCallback onRemove;

  String get _weightText {
    final kg = set.targetWeightKg;
    if (kg == null) {
      return '';
    }
    final value = unit == WeightUnit.kg
        ? WeightConverter.roundKg(kg)
        : WeightConverter.kgToLb(kg);
    return WeightConverter.format(value);
  }

  @override
  Widget build(BuildContext context) {
    final keyBase = '${exerciseId}_${set.setNumber}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '${set.setNumber}',
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 3,
            child: TextFormField(
              key: Key('set_weight_$keyBase'),
              initialValue: _weightText,
              style: AppTypography.secondary.copyWith(color: AppColors.text),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                isDense: true,
                suffixText: unit.label,
                hintText: '—',
              ),
              validator: RoutineValidators.weight,
              onChanged: (value) {
                final parsed = double.tryParse(
                  value.trim().replaceAll(',', '.'),
                );
                final kg = parsed == null
                    ? null
                    : (unit == WeightUnit.kg
                          ? WeightConverter.roundKg(parsed)
                          : WeightConverter.lbToKg(parsed));
                onChanged((current) => current.copyWith(targetWeightKg: kg));
              },
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 2,
            child: TextFormField(
              key: Key('set_reps_$keyBase'),
              initialValue: set.targetReps.toString(),
              style: AppTypography.secondary.copyWith(color: AppColors.text),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(isDense: true),
              validator: RoutineValidators.reps,
              onChanged: (value) {
                final parsed = int.tryParse(value.trim());
                if (parsed != null) {
                  onChanged((current) => current.copyWith(targetReps: parsed));
                }
              },
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 2,
            child: TextFormField(
              key: Key('set_rir_$keyBase'),
              initialValue: set.targetRir?.toString() ?? '',
              style: AppTypography.secondary.copyWith(color: AppColors.text),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(isDense: true, hintText: '—'),
              validator: RoutineValidators.rir,
              onChanged: (value) {
                final text = value.trim();
                final parsed = text.isEmpty ? null : int.tryParse(text);
                onChanged((current) => current.copyWith(targetRir: parsed));
              },
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            flex: 2,
            child: TextFormField(
              key: Key('set_rest_$keyBase'),
              initialValue: set.restSeconds.toString(),
              style: AppTypography.secondary.copyWith(color: AppColors.text),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(isDense: true, suffixText: 's'),
              validator: RoutineValidators.rest,
              onChanged: (value) {
                final parsed = int.tryParse(value.trim());
                if (parsed != null) {
                  onChanged((current) => current.copyWith(restSeconds: parsed));
                }
              },
            ),
          ),
          IconButton(
            key: Key('remove_set_$keyBase'),
            onPressed: canRemove ? onRemove : null,
            icon: const Icon(Icons.remove_circle_outline, size: 20),
            tooltip: 'Quitar serie',
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}
