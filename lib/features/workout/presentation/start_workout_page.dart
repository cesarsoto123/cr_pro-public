import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_colors.dart';
import '../../../app/design/app_spacing.dart';
import '../../../app/design/app_typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_empty_state.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_skeleton.dart';
import '../../home/domain/home_insights.dart';
import '../../home/presentation/home_controller.dart';
import '../../routines/domain/routine_template_summary.dart';
import '../../routines/presentation/template_list_controller.dart';
import '../domain/workout_models.dart';
import 'workout_controller.dart';
import 'workout_start.dart';

/// Entrenar module: resume the open session or pick how to start a new one.
class StartWorkoutPage extends ConsumerStatefulWidget {
  const StartWorkoutPage({super.key});

  @override
  ConsumerState<StartWorkoutPage> createState() => _StartWorkoutPageState();
}

class _StartWorkoutPageState extends ConsumerState<StartWorkoutPage> {
  bool _starting = false;

  Future<void> _runStart(Future<void> Function() task) async {
    if (_starting) {
      return;
    }

    setState(() => _starting = true);
    try {
      await task();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is AppError
                  ? error.message
                  : 'No se pudo iniciar el entrenamiento.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _starting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final workoutAsync = ref.watch(workoutProvider);
    final active = workoutAsync.value;
    final templatesAsync = ref.watch(templateListProvider);
    final insights = ref.watch(homeInsightsControllerProvider).value;
    final sessionLoading = workoutAsync.isLoading && !workoutAsync.hasValue;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          return;
        }
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/home');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('train_back'),
            tooltip: 'Volver',
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/home');
              }
            },
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: const Text('Entrenar'),
        ),
        body: SafeArea(
          top: false,
          child: workoutAsync.hasError
              ? _SessionError(
                  error: workoutAsync.error!,
                  onRetry: () => ref.invalidate(workoutProvider),
                )
              : sessionLoading
              ? const _SessionLoading()
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        active == null
                            ? 'Elige cómo quieres empezar tu sesión.'
                            : 'Tienes un entrenamiento en curso.',
                        style: AppTypography.secondary.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (_starting) ...[
                        const SizedBox(height: AppSpacing.sm),
                        const _StartingNotice(),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      if (active != null)
                        _ResumeCard(session: active)
                      else ...[
                        templatesAsync.when(
                          loading: () => const _TemplatesLoading(),
                          error: (error, _) => _TemplatesError(
                            message: error is AppError
                                ? error.message
                                : 'No se pudieron cargar las plantillas.',
                            onRetry: () => ref.invalidate(templateListProvider),
                          ),
                          data: (templates) {
                            if (templates.isEmpty) {
                              return _EmptyTemplates(
                                onCreate: () => context.push('/templates/new'),
                              );
                            }

                            final suggested = _suggestedFor(
                              insights,
                              templates,
                            );
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _SuggestedCard(
                                  title: suggested.title,
                                  exerciseCount: suggested.exerciseCount,
                                  onStart: _starting
                                      ? null
                                      : () => _runStart(
                                          () => startWorkoutFromTemplate(
                                            context,
                                            ref,
                                            suggested.id,
                                          ),
                                        ),
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                const AppSectionHeader(
                                  title: 'Elegir plantilla',
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                for (var i = 0; i < templates.length; i++) ...[
                                  _TemplateCard(
                                    template: templates[i],
                                    onStart: _starting
                                        ? null
                                        : () => _runStart(
                                            () => startWorkoutFromTemplate(
                                              context,
                                              ref,
                                              templates[i].id,
                                            ),
                                          ),
                                  ),
                                  if (i < templates.length - 1)
                                    const SizedBox(height: AppSpacing.sm),
                                ],
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        _FreestyleCard(
                          onTap: _starting
                              ? null
                              : () => _runStart(
                                  () => startFreestyleWorkout(context, ref),
                                ),
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

({String id, String title, int exerciseCount}) _suggestedFor(
  HomeInsights? insights,
  List<RoutineTemplateSummary> templates,
) {
  final next = insights?.nextRoutine;
  if (next != null) {
    for (final template in templates) {
      if (template.id == next.id) {
        return (
          id: template.id,
          title: template.title,
          exerciseCount: template.exerciseCount,
        );
      }
    }
  }

  final first = templates.first;
  return (id: first.id, title: first.title, exerciseCount: first.exerciseCount);
}

class _SuggestedCard extends StatelessWidget {
  const _SuggestedCard({
    required this.title,
    required this.exerciseCount,
    required this.onStart,
  });

  final String title;
  final int exerciseCount;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Siguiente: $title. Empezar',
      child: AppCard(
        key: const Key('suggested_card'),
        onTap: onStart,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Siguiente',
              style: AppTypography.label.copyWith(color: AppColors.sky),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.headline.copyWith(
                fontSize: 24,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _exerciseLabel(exerciseCount),
              style: AppTypography.secondary.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppPrimaryButton(
              key: const Key('start_suggested'),
              label: 'Empezar',
              icon: Icons.play_arrow_rounded,
              onPressed: onStart,
            ),
          ],
        ),
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({required this.template, required this.onStart});

  final RoutineTemplateSummary template;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final enabled = onStart != null;

    return Semantics(
      button: true,
      label: 'Empezar ${template.title}',
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: AppCard(
          key: Key('start_template_${template.id}'),
          onTap: onStart,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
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
                        fontSize: 16,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _exerciseLabel(template.exerciseCount),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FreestyleCard extends StatelessWidget {
  const _FreestyleCard({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;

    return Semantics(
      button: true,
      label: 'Empezar sesión vacía',
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: AppCard(
          key: const Key('start_freestyle'),
          onTap: onTap,
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.violet.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadii.control),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  color: AppColors.violet,
                  size: 24,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sesión vacía',
                      style: AppTypography.title.copyWith(
                        fontSize: 16,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Empieza desde cero y agrega ejercicios sobre la marcha.',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.session});

  final ActiveSession session;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Reanudar ${session.title}',
      child: AppCard(
        key: const Key('resume_workout'),
        onTap: () => context.push('/workout'),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.sky, AppColors.violet],
                ),
                borderRadius: BorderRadius.circular(AppRadii.pill),
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: Color(0xFF06101A),
                size: 30,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reanudar',
                    style: AppTypography.title.copyWith(
                      fontSize: 18,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    session.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.secondary.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Continúa donde lo dejaste.',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTemplates extends StatelessWidget {
  const _EmptyTemplates({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      icon: Icons.view_list_rounded,
      title: 'Tu primera rutina',
      body: 'Crea una plantilla para entrenar con estructura o empieza con una sesión vacía.',
      action: AppPrimaryButton(
        key: const Key('create_first_template'),
        label: 'Crear primera rutina',
        icon: Icons.add_rounded,
        onPressed: onCreate,
      ),
    );
  }
}

class _TemplatesLoading extends StatelessWidget {
  const _TemplatesLoading();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSkeleton(
          height: 136,
          radius: BorderRadius.all(Radius.circular(AppRadii.card)),
        ),
        SizedBox(height: AppSpacing.lg),
        AppSkeleton(height: 20, width: 148),
        SizedBox(height: AppSpacing.sm),
        AppSkeleton(height: 64),
        SizedBox(height: AppSpacing.xs),
        AppSkeleton(height: 64),
      ],
    );
  }
}

class _SessionLoading extends StatelessWidget {
  const _SessionLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSkeleton(height: 16, width: 220),
          SizedBox(height: AppSpacing.lg),
          AppSkeleton(
            height: 120,
            radius: BorderRadius.all(Radius.circular(AppRadii.card)),
          ),
          SizedBox(height: AppSpacing.lg),
          AppSkeleton(height: 72),
          SizedBox(height: AppSpacing.sm),
          AppSkeleton(height: 72),
        ],
      ),
    );
  }
}

class _StartingNotice extends StatelessWidget {
  const _StartingNotice();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.sky,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          'Iniciando sesión…',
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _SessionError extends StatelessWidget {
  const _SessionError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = error is AppError
        ? (error as AppError).message
        : 'No pudimos recuperar tu entrenamiento.';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'No pudimos cargar tu sesión',
                style: AppTypography.title.copyWith(
                  fontSize: 16,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                message,
                style: AppTypography.secondary.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppSecondaryButton(
                key: const Key('retry_workout'),
                label: 'Reintentar',
                onPressed: onRetry,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TemplatesError extends StatelessWidget {
  const _TemplatesError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'No pudimos cargar las plantillas',
            style: AppTypography.title.copyWith(
              fontSize: 16,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            style: AppTypography.secondary.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppSecondaryButton(label: 'Reintentar', onPressed: onRetry),
        ],
      ),
    );
  }
}

String _exerciseLabel(int count) =>
    count == 1 ? '1 ejercicio' : '$count ejercicios';
