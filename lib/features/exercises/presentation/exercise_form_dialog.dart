import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_colors.dart';
import '../../../app/design/app_spacing.dart';
import '../../../app/design/app_typography.dart';
import '../../../core/result/result.dart';
import '../domain/exercise.dart';
import '../domain/exercise_validators.dart';
import '../domain/muscle_group.dart';
import 'catalog_controller.dart';

/// Opens the create/edit form and reports whether the catalog changed.
Future<bool> showExerciseForm(
  BuildContext context, {
  Exercise? exercise,
}) async {
  final changed = await showDialog<bool>(
    context: context,
    builder: (_) => ExerciseFormDialog(exercise: exercise),
  );

  if (changed == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          exercise == null ? 'Ejercicio creado.' : 'Ejercicio actualizado.',
        ),
      ),
    );
  }

  return changed == true;
}

/// Opens the create form and returns the newly created exercise.
///
/// Used by the workout/template picker so the new private exercise can be
/// added to the session immediately.
Future<Exercise?> showExerciseCreator(
  BuildContext context, {
  String? initialName,
}) async {
  final result = await showDialog<Object?>(
    context: context,
    builder: (_) =>
        ExerciseFormDialog(initialName: initialName, returnExercise: true),
  );

  return result is Exercise ? result : null;
}

class ExerciseFormDialog extends ConsumerStatefulWidget {
  const ExerciseFormDialog({
    super.key,
    this.exercise,
    this.initialName,
    this.returnExercise = false,
  });

  final Exercise? exercise;
  final String? initialName;
  final bool returnExercise;

  @override
  ConsumerState<ExerciseFormDialog> createState() => _ExerciseFormDialogState();
}

class _ExerciseFormDialogState extends ConsumerState<ExerciseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late MuscleGroup _group;

  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.exercise?.name ?? widget.initialName ?? '',
    );
    _group = widget.exercise?.muscleGroup ?? MuscleGroup.pecho;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final controller = ref.read(catalogProvider.notifier);
    final result = widget.exercise == null
        ? await controller.createExercise(
            name: _nameController.text,
            muscleGroup: _group,
          )
        : await controller.updateExercise(
            id: widget.exercise!.id,
            name: _nameController.text,
            muscleGroup: _group,
          );

    if (!mounted) {
      return;
    }

    setState(() => _isSaving = false);

    switch (result) {
      case Ok<Exercise>(value: final exercise):
        Navigator.of(context).pop(widget.returnExercise ? exercise : true);
      case Failure<Exercise>(error: final error):
        setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.bgElevated,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.sheet),
        side: const BorderSide(color: AppColors.border),
      ),
      title: Text(
        widget.exercise == null ? 'Nuevo ejercicio' : 'Editar ejercicio',
        style: AppTypography.title.copyWith(color: AppColors.text),
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const Key('exercise_name'),
                controller: _nameController,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  prefixIcon: Icon(Icons.fitness_center),
                ),
                validator: ExerciseValidators.name,
                onFieldSubmitted: (_) {
                  if (!_isSaving) {
                    _save();
                  }
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<MuscleGroup>(
                key: const Key('exercise_group'),
                initialValue: _group,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Grupo muscular',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: [
                  for (final group in MuscleGroup.values)
                    DropdownMenuItem(value: group, child: Text(group.label)),
                ],
                onChanged: _isSaving
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _group = value);
                        }
                      },
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  _error!,
                  style: AppTypography.caption.copyWith(color: AppColors.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('exercise_save'),
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Guardar'),
        ),
      ],
    );
  }
}
