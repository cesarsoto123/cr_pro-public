import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/design/app_colors.dart';
import '../../../../app/design/app_spacing.dart';
import '../../../../app/design/app_typography.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/result/result.dart';
import '../../../../core/utils/search_normalizer.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/error_view.dart';
import '../../domain/exercise.dart';
import '../../domain/muscle_group.dart';
import '../catalog_controller.dart';
import '../exercise_form_dialog.dart';

/// Body-only exercise catalog for the Rutinas hub and the legacy wrapper.
class CatalogView extends ConsumerStatefulWidget {
  const CatalogView({super.key});

  @override
  ConsumerState<CatalogView> createState() => _CatalogViewState();
}

class _CatalogViewState extends ConsumerState<CatalogView> {
  final _searchController = TextEditingController();

  String _query = '';
  MuscleGroup? _selectedGroup;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Exercise> _filter(List<Exercise> exercises) {
    final query = normalizeForSearch(_query.trim());

    return exercises.where((exercise) {
      if (!exercise.isActive) {
        return false;
      }
      if (_selectedGroup != null && exercise.muscleGroup != _selectedGroup) {
        return false;
      }
      if (query.isNotEmpty &&
          !normalizeForSearch(exercise.name).contains(query)) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _confirmDeactivate(Exercise exercise) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Desactivar ejercicio'),
        content: Text(
          '“${exercise.name}” dejará de aparecer en el catálogo, pero se '
          'conservará en tu historial.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Desactivar'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    final result = await ref
        .read(catalogProvider.notifier)
        .deactivateExercise(exercise.id);

    if (!mounted) {
      return;
    }

    switch (result) {
      case Ok<Exercise>():
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Ejercicio desactivado.')));
      case Failure<Exercise>(error: final error):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalogAsync = ref.watch(catalogProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: TextField(
            key: const Key('catalog_search'),
            controller: _searchController,
            style: AppTypography.body.copyWith(color: AppColors.text),
            decoration: const InputDecoration(
              hintText: 'Buscar ejercicio',
              prefixIcon: Icon(Icons.search, size: 20),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
        ),
        SizedBox(
          height: 48,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                AppChip(
                  key: const Key('muscle_chip_all'),
                  label: 'Todos',
                  selected: _selectedGroup == null,
                  onTap: () => setState(() => _selectedGroup = null),
                ),
                for (final group in MuscleGroup.values)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: AppChip(
                      key: Key('muscle_chip_${group.name}'),
                      label: group.label,
                      selected: _selectedGroup == group,
                      onTap: () => setState(
                        () => _selectedGroup = _selectedGroup == group
                            ? null
                            : group,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Expanded(
          child: catalogAsync.when(
            loading: () => ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
              itemCount: 5,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
              itemBuilder: (_, _) => const AppSkeleton(height: 68),
            ),
            error: (error, _) => ErrorView(
              message: error is AppError
                  ? error.message
                  : 'No se pudo cargar el catálogo.',
              onRetry: () => ref.invalidate(catalogProvider),
            ),
            data: (data) {
              final exercises = _filter(data.exercises);

              return Column(
                children: [
                  if (data.fromCache)
                    _CacheBanner(
                      onRetry: () => ref.invalidate(catalogProvider),
                    ),
                  Expanded(
                    child: exercises.isEmpty
                        ? _EmptyFilter(
                            hasFilters:
                                _query.trim().isNotEmpty ||
                                _selectedGroup != null,
                            onClear: () {
                              _searchController.clear();
                              setState(() {
                                _query = '';
                                _selectedGroup = null;
                              });
                            },
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                            itemCount: exercises.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppSpacing.xs),
                            itemBuilder: (context, index) {
                              final exercise = exercises[index];
                              return _ExerciseCard(
                                key: Key('exercise_${exercise.id}'),
                                exercise: exercise,
                                onEdit: () => showExerciseForm(
                                  context,
                                  exercise: exercise,
                                ),
                                onDeactivate: () =>
                                    _confirmDeactivate(exercise),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({
    super.key,
    required this.exercise,
    required this.onEdit,
    required this.onDeactivate,
  });

  final Exercise exercise;
  final VoidCallback onEdit;
  final VoidCallback onDeactivate;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: exercise.isCustom
                  ? AppColors.violet.withValues(alpha: 0.14)
                  : AppColors.sky.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(AppRadii.control),
            ),
            child: Icon(
              exercise.isCustom
                  ? Icons.auto_awesome_rounded
                  : Icons.fitness_center_rounded,
              size: 20,
              color: exercise.isCustom ? AppColors.violet : AppColors.sky,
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
                    fontVariations: const [FontVariation('wght', 600)],
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  exercise.isCustom
                      ? '${exercise.muscleGroup.label} · Personalizado'
                      : exercise.muscleGroup.label,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (exercise.isCustom)
            PopupMenuButton<String>(
              icon: const Icon(
                Icons.more_horiz_rounded,
                color: AppColors.textTertiary,
              ),
              onSelected: (value) {
                if (value == 'edit') {
                  onEdit();
                } else if (value == 'deactivate') {
                  onDeactivate();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'edit', child: Text('Editar')),
                PopupMenuItem(value: 'deactivate', child: Text('Desactivar')),
              ],
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}

class _EmptyFilter extends StatelessWidget {
  const _EmptyFilter({required this.hasFilters, required this.onClear});

  final bool hasFilters;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    if (!hasFilters) {
      return const AppEmptyState(
        icon: Icons.fitness_center_rounded,
        title: 'Tu catálogo está vacío',
        body: 'Agrega un ejercicio personalizado para empezar.',
        action: SizedBox.shrink(),
      );
    }

    return AppEmptyState(
      icon: Icons.filter_alt_off_rounded,
      title: 'Sin resultados',
      body: 'No hay ejercicios que coincidan con el filtro.',
      action: TextButton(
        onPressed: onClear,
        child: const Text('Limpiar filtros'),
      ),
    );
  }
}

class _CacheBanner extends StatelessWidget {
  const _CacheBanner({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 18,
            color: AppColors.warning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Mostrando el catálogo en caché (sin conexión).',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
