import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_colors.dart';
import '../../../app/design/app_typography.dart';
import '../../../app/widgets/app_shell.dart';
import '../../../core/widgets/app_chip.dart';
import '../../exercises/presentation/exercise_form_dialog.dart';
import '../../exercises/presentation/widgets/catalog_view.dart';
import '../../workout/presentation/workout_controller.dart';
import '../../workout/presentation/workout_start.dart';
import 'widgets/template_list_view.dart';

/// Rutinas hub: routine templates and the exercise catalog in one surface.
class RoutinesPage extends ConsumerStatefulWidget {
  const RoutinesPage({super.key, this.initialSegment = 0});

  /// `0` shows plantillas, `1` shows the catalog.
  final int initialSegment;

  @override
  ConsumerState<RoutinesPage> createState() => _RoutinesPageState();
}

class _RoutinesPageState extends ConsumerState<RoutinesPage> {
  late int _segment;
  late final Set<int> _visited;

  @override
  void initState() {
    super.initState();
    _segment = widget.initialSegment.clamp(0, 1);
    _visited = {_segment};
  }

  void _selectSegment(int segment) {
    if (_segment == segment) {
      return;
    }
    setState(() {
      _segment = segment;
      _visited.add(segment);
    });
  }

  void _openNewTemplate() {
    context.push('/templates/new');
  }

  void _goToTab(int index) {
    switch (index) {
      case 0:
        context.go('/home');
        return;
      case 1:
        context.go('/progress');
        return;
      case 3:
        if (_segment != 0) {
          context.go('/templates');
        }
        return;
      case 4:
        context.go('/profile');
        return;
    }
  }

  Widget _buildFab() {
    final isCatalog = _segment == 1;

    return FloatingActionButton.extended(
      key: Key(isCatalog ? 'catalog_add' : 'template_add'),
      onPressed: isCatalog ? () => showExerciseForm(context) : _openNewTemplate,
      backgroundColor: AppColors.sky,
      foregroundColor: const Color(0xFF06101A),
      elevation: 0,
      highlightElevation: 0,
      icon: const Icon(Icons.add, size: 20),
      label: Text(isCatalog ? 'Nuevo ejercicio' : 'Nueva plantilla'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeSession = ref.watch(workoutProvider).value;

    return AppShell(
      selectedIndex: 3,
      hasActiveSession: activeSession != null,
      onTrain: () => openTrainModule(context, ref),
      onDestinationSelected: _goToTab,
      floatingActionButton: _buildFab(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rutinas',
                  key: const Key('routines_title'),
                  style: AppTypography.headline.copyWith(color: AppColors.text),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tus plantillas y el catálogo de ejercicios.',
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
                  key: const Key('routines_segment_templates'),
                  label: 'Plantillas',
                  selected: _segment == 0,
                  onTap: () => _selectSegment(0),
                ),
                const SizedBox(width: 8),
                AppChip(
                  key: const Key('routines_segment_catalog'),
                  label: 'Catálogo',
                  selected: _segment == 1,
                  onTap: () => _selectSegment(1),
                ),
              ],
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _segment,
              children: [
                TemplateListView(onCreate: _openNewTemplate),
                _visited.contains(1)
                    ? const CatalogView()
                    : const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
