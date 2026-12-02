import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_colors.dart';
import '../../../app/design/app_spacing.dart';
import '../../../app/design/app_typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/utils/search_normalizer.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../domain/exercise.dart';
import 'catalog_controller.dart';
import 'exercise_form_dialog.dart';

class ExercisePickerSheet extends ConsumerStatefulWidget {
  const ExercisePickerSheet({super.key, this.excludedIds = const {}});

  final Set<String> excludedIds;

  @override
  ConsumerState<ExercisePickerSheet> createState() =>
      _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends ConsumerState<ExercisePickerSheet> {
  final _searchController = TextEditingController();

  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _createExercise() async {
    final created = await showExerciseCreator(
      context,
      initialName: _query.trim(),
    );
    if (created != null && mounted) {
      Navigator.of(context).pop(created);
    }
  }

  Widget _createButton({Key? key}) {
    final query = _query.trim();
    final label = query.isEmpty ? 'Crear ejercicio' : 'Crear "$query"';
    return TextButton.icon(
      key: key,
      onPressed: _createExercise,
      icon: const Icon(Icons.add_rounded, size: 20),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalogAsync = ref.watch(catalogProvider);

    return SafeArea(
      top: false,
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderStrong,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Elegir ejercicio',
                    style: AppTypography.title.copyWith(color: AppColors.text),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  tooltip: 'Cerrar',
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: TextField(
              key: const Key('exercise_picker_search'),
              controller: _searchController,
              style: AppTypography.body.copyWith(color: AppColors.text),
              decoration: const InputDecoration(
                hintText: 'Buscar',
                prefixIcon: Icon(Icons.search, size: 20),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _createButton(key: const Key('exercise_picker_create')),
            ),
          ),
          Expanded(
            child: catalogAsync.when(
              loading: () => ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                itemCount: 5,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.xs),
                itemBuilder: (_, _) => const AppSkeleton(height: 64),
              ),
              error: (error, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    error is AppError
                        ? error.message
                        : 'No se pudo cargar el catálogo.',
                    textAlign: TextAlign.center,
                    style: AppTypography.secondary.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              data: (data) {
                final query = normalizeForSearch(_query.trim());
                final exercises = data.exercises.where((exercise) {
                  if (!exercise.isActive) {
                    return false;
                  }
                  if (widget.excludedIds.contains(exercise.id)) {
                    return false;
                  }
                  if (query.isNotEmpty &&
                      !normalizeForSearch(exercise.name).contains(query)) {
                    return false;
                  }
                  return true;
                }).toList();

                if (exercises.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'No hay ejercicios disponibles.',
                            textAlign: TextAlign.center,
                            style: AppTypography.secondary.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          _createButton(
                            key: const Key('exercise_picker_create_empty'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: exercises.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final exercise = exercises[index];
                    return AppCard(
                      key: Key('exercise_pick_${exercise.id}'),
                      onTap: () => Navigator.of(context).pop(exercise),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.sky.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(
                                AppRadii.control,
                              ),
                            ),
                            child: const Icon(
                              Icons.fitness_center_rounded,
                              size: 18,
                              color: AppColors.sky,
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
                                Text(
                                  exercise.muscleGroup.label,
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.add_rounded,
                            size: 20,
                            color: AppColors.sky,
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Future<Exercise?> showExercisePicker(
  BuildContext context, {
  required Set<String> excludedIds,
}) {
  return showModalBottomSheet<Exercise>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.bgElevated,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.sheet)),
    ),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.85,
      child: ExercisePickerSheet(excludedIds: excludedIds),
    ),
  );
}
