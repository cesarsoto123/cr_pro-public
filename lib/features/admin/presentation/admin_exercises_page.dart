import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_colors.dart';
import '../../../app/design/app_spacing.dart';
import '../../../app/design/app_typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/result/result.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../../core/widgets/error_view.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/domain/exercise_validators.dart';
import '../../exercises/domain/muscle_group.dart';
import '../data/admin_providers.dart';

class AdminExercisesPage extends ConsumerWidget {
  const AdminExercisesPage({super.key});

  Future<void> _showForm(
    BuildContext context,
    WidgetRef ref, {
    Exercise? exercise,
  }) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _AdminExerciseDialog(exercise: exercise),
    );
    if (changed == true && context.mounted) {
      ref.invalidate(adminGlobalExercisesProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            exercise == null
                ? 'Ejercicio global creado.'
                : 'Ejercicio actualizado.',
          ),
        ),
      );
    }
  }

  Future<void> _toggleActive(
    BuildContext context,
    WidgetRef ref,
    Exercise exercise,
  ) async {
    final result = await ref
        .read(adminRepositoryProvider)
        .setExerciseActive(id: exercise.id, active: !exercise.isActive);
    if (!context.mounted) {
      return;
    }
    switch (result) {
      case Ok<Exercise>():
        ref.invalidate(adminGlobalExercisesProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              exercise.isActive
                  ? 'Ejercicio desactivado.'
                  : 'Ejercicio activado.',
            ),
          ),
        );
      case Failure<Exercise>(error: final error):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exercisesAsync = ref.watch(adminGlobalExercisesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Ejercicios globales')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('admin_exercise_add'),
        onPressed: () => _showForm(context, ref),
        backgroundColor: AppColors.sky,
        foregroundColor: const Color(0xFF06101A),
        elevation: 0,
        highlightElevation: 0,
        icon: const Icon(Icons.add, size: 20),
        label: const Text('Nuevo global'),
      ),
      body: exercisesAsync.when(
        loading: () => ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
          itemCount: 5,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (_, _) => const AppSkeleton(height: 76),
        ),
        error: (error, _) => ErrorView(
          message: error is AppError
              ? error.message
              : 'No se pudieron cargar los ejercicios.',
          onRetry: () => ref.invalidate(adminGlobalExercisesProvider),
        ),
        data: (exercises) {
          if (exercises.isEmpty) {
            return AppEmptyState(
              icon: Icons.public_rounded,
              title: 'Sin ejercicios globales',
              body: 'Crea el primer ejercicio base del catálogo.',
              action: AppSecondaryButton(
                label: 'Nuevo global',
                icon: Icons.add,
                onPressed: () => _showForm(context, ref),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
            itemCount: exercises.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, index) {
              final exercise = exercises[index];
              return AppCard(
                key: Key('admin_exercise_${exercise.id}'),
                padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.violet.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(AppRadii.control),
                      ),
                      child: const Icon(
                        Icons.public_rounded,
                        size: 20,
                        color: AppColors.violet,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            exercise.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.body.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              fontVariations: const [
                                FontVariation('wght', 600),
                              ],
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${exercise.muscleGroup.label}'
                            '${exercise.isActive ? '' : ' · Inactivo'}',
                            style: AppTypography.caption.copyWith(
                              color: exercise.isActive
                                  ? AppColors.textSecondary
                                  : AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      key: Key('admin_exercise_toggle_${exercise.id}'),
                      value: exercise.isActive,
                      onChanged: (_) => _toggleActive(context, ref, exercise),
                    ),
                    IconButton(
                      key: Key('admin_exercise_edit_${exercise.id}'),
                      onPressed: () =>
                          _showForm(context, ref, exercise: exercise),
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: 'Editar',
                      color: AppColors.textTertiary,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _AdminExerciseDialog extends ConsumerStatefulWidget {
  const _AdminExerciseDialog({this.exercise});

  final Exercise? exercise;

  @override
  ConsumerState<_AdminExerciseDialog> createState() =>
      _AdminExerciseDialogState();
}

class _AdminExerciseDialogState extends ConsumerState<_AdminExerciseDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late MuscleGroup _group;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.exercise?.name ?? '');
    _group = widget.exercise?.muscleGroup ?? MuscleGroup.pecho;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final repo = ref.read(adminRepositoryProvider);
    final result = widget.exercise == null
        ? await repo.createGlobalExercise(
            name: _nameController.text,
            muscleGroup: _group,
          )
        : await repo.updateGlobalExercise(
            id: widget.exercise!.id,
            name: _nameController.text,
            muscleGroup: _group,
          );

    if (!mounted) {
      return;
    }

    setState(() => _isSaving = false);

    switch (result) {
      case Ok<Exercise>():
        Navigator.of(context).pop(true);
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
        widget.exercise == null ? 'Nuevo ejercicio global' : 'Editar global',
        style: AppTypography.title.copyWith(color: AppColors.text),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('admin_exercise_name'),
              controller: _nameController,
              style: AppTypography.body.copyWith(color: AppColors.text),
              decoration: const InputDecoration(labelText: 'Nombre'),
              validator: ExerciseValidators.name,
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<MuscleGroup>(
              initialValue: _group,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Grupo muscular'),
              items: [
                for (final group in MuscleGroup.values)
                  DropdownMenuItem(value: group, child: Text(group.label)),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _group = value);
                }
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _error!,
                style: AppTypography.caption.copyWith(color: AppColors.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('admin_exercise_save'),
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
