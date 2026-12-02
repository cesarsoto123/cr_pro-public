import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/design/app_colors.dart';
import '../../../../app/design/app_spacing.dart';
import '../../../../app/design/app_typography.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../core/result/result.dart';
import '../../../../core/utils/date_labels.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../../core/widgets/error_view.dart';
import '../../domain/routine_template_summary.dart';
import '../template_list_controller.dart';

/// Body-only list of routine templates for the Rutinas hub.
class TemplateListView extends ConsumerWidget {
  const TemplateListView({super.key, required this.onCreate});

  final VoidCallback onCreate;

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    RoutineTemplateSummary template,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar plantilla'),
        content: Text(
          '¿Eliminar “${template.title}”? Las sesiones históricas se '
          'conservarán.',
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

    if (confirmed != true) {
      return;
    }

    final result = await ref
        .read(templateListProvider.notifier)
        .deleteTemplate(template.id);

    if (!context.mounted) {
      return;
    }

    switch (result) {
      case Ok<bool>():
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Plantilla eliminada.')));
      case Failure<bool>(error: final error):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final templatesAsync = ref.watch(templateListProvider);

    return templatesAsync.when(
      loading: () => ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        itemCount: 4,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
        itemBuilder: (_, _) => const AppSkeleton(height: 96),
      ),
      error: (error, _) => ErrorView(
        message: error is AppError
            ? error.message
            : 'No se pudieron cargar las plantillas.',
        onRetry: () => ref.invalidate(templateListProvider),
      ),
      data: (templates) {
        if (templates.isEmpty) {
          return AppEmptyState(
            icon: Icons.list_alt_rounded,
            title: 'Aún no tienes plantillas',
            body: 'Crea tu primera rutina y reutilízala en cada entrenamiento.',
            action: AppSecondaryButton(
              key: const Key('template_empty_create'),
              label: 'Nueva plantilla',
              icon: Icons.add,
              onPressed: onCreate,
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
          itemCount: templates.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, index) {
            final template = templates[index];
            return _TemplateCard(
              key: Key('template_${template.id}'),
              template: template,
              onOpen: () => context.push('/templates/${template.id}'),
              onDelete: () => _confirmDelete(context, ref, template),
            );
          },
        );
      },
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    super.key,
    required this.template,
    required this.onOpen,
    required this.onDelete,
  });

  final RoutineTemplateSummary template;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final names = template.exerciseNames.take(3).join(' · ');
    final hasMore = template.exerciseNames.length > 3;

    return AppCard(
      onTap: onOpen,
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, 12, 4, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  template.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title.copyWith(
                    fontSize: 17,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${template.exerciseCount} '
                  '${template.exerciseCount == 1 ? 'ejercicio' : 'ejercicios'}'
                  ' · Actualizada: '
                  '${DateLabels.relativeDate(template.updatedAt)}',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (names.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    hasMore ? '$names…' : names,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.secondary.copyWith(
                      fontSize: 13,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            key: Key('template_delete_${template.id}'),
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Eliminar plantilla',
            color: AppColors.textTertiary,
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AppColors.textTertiary,
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}
