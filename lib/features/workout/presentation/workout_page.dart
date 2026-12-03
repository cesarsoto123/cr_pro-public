import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_colors.dart';
import '../../../app/design/app_spacing.dart';
import '../../../app/design/app_typography.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/result/result.dart';
import '../../../core/services/notification_providers.dart';
import '../../../core/widgets/app_card.dart';
import '../../auth/domain/weight_unit.dart';
import '../../auth/presentation/session_controller.dart';
import '../../exercises/presentation/exercise_picker_sheet.dart';
import '../../home/data/home_providers.dart';
import '../../home/presentation/home_controller.dart';
import '../../routines/data/routine_providers.dart';
import '../../routines/domain/routine_template.dart';
import '../data/workout_providers.dart';
import '../domain/finish_models.dart';
import '../domain/workout_models.dart';
import '../domain/workout_progress.dart';
import '../domain/workout_timer.dart';
import 'widgets/finish_summary_sheet.dart';
import 'widgets/workout_exercise_card.dart';
import 'workout_controller.dart';

class WorkoutPage extends ConsumerStatefulWidget {
  const WorkoutPage({super.key});

  @override
  ConsumerState<WorkoutPage> createState() => _WorkoutPageState();
}

class _WorkoutPageState extends ConsumerState<WorkoutPage> {
  Timer? _ticker;
  late final ValueNotifier<int> _nowMs;
  bool _preparingFinish = false;
  bool _reordering = false;

  @override
  void initState() {
    super.initState();
    _nowMs = ValueNotifier<int>(DateTime.now().millisecondsSinceEpoch);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        _nowMs.value = DateTime.now().millisecondsSinceEpoch;
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _nowMs.dispose();
    super.dispose();
  }

  /// The only rest the page shows: a future one, most recently started.
  ///
  /// Expired rests are never rendered, so the page does not keep a
  /// "Descanso completado" state on screen after the countdown ends.
  ({String exerciseId, ActiveSet set})? _activeRest(
    ActiveSession session,
    int nowMs,
  ) {
    final rest = activeRestAt(session, nowMs);
    if (rest == null) {
      return null;
    }
    return (exerciseId: rest.exercise.exerciseId, set: rest.set);
  }

  Future<void> _confirmDiscard(ActiveSession session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Descartar entrenamiento'),
        content: const Text(
          'Se perderán los datos de esta sesión. ¿Quieres salir?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Continuar entrenando'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Descartar y salir'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    await _discardAndExit();
  }

  Future<void> _discardAndExit() async {
    await ref.read(workoutProvider.notifier).discard();
    if (!mounted) {
      return;
    }
    context.go('/home');
  }

  Future<String?> _promptTemplateTitle(String initial) async {
    final controller = TextEditingController(text: initial);
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Guardar como plantilla'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Título'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(
              controller.text.trim().isEmpty ? initial : controller.text.trim(),
            ),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    controller.dispose();
    return title;
  }

  Future<void> _finish() async {
    if (_preparingFinish) {
      return;
    }

    final session = ref.read(workoutProvider).value;
    if (session == null) {
      return;
    }

    final hasInvalidSet = session.exercises.any(
      (exercise) => exercise.sets.any(
        (set) => set.completed && (set.reps == null || set.reps! <= 0),
      ),
    );
    if (hasInvalidSet) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Completa las repeticiones de las series marcadas antes de finalizar.',
          ),
        ),
      );
      return;
    }

    if (WorkoutChangeDetector.isEmpty(session)) {
      await _finishWithoutCompletedSets(session);
      return;
    }

    final unit =
        ref.read(sessionProvider).profile?.preferredUnit ?? WeightUnit.kg;
    final zeroWeightSets = WorkoutChangeDetector.zeroWeightCompletedSets(
      session,
    );
    if (zeroWeightSets > 0) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Series sin peso'),
          content: Text(
            zeroWeightSets == 1
                ? 'Hay 1 serie completada con 0 ${unit.label}. Si es de peso '
                      'corporal, puedes guardarla así. Si no, vuelve y corrige '
                      'el peso.'
                : 'Hay $zeroWeightSets series completadas con 0 ${unit.label}. '
                      'Si son de peso corporal, puedes guardarlas así. Si no, '
                      'vuelve y corrige el peso.',
          ),
          actions: [
            TextButton(
              key: const Key('zero_weight_review'),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Revisar'),
            ),
            FilledButton(
              key: const Key('zero_weight_confirm'),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Guardar igual'),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) {
        return;
      }
    }

    // The user has committed to finishing. Cancel rest notifications now so a
    // timer cannot fire while the summary is open. Notifications are
    // best-effort: a plugin failure must not block saving the workout.
    try {
      await ref.read(notificationSchedulerProvider).cancelAll();
    } catch (_) {
      // Keep the finish flow available even if the OS notification layer fails.
    }
    if (!mounted) {
      return;
    }

    var hasStructuralChanges = false;
    var templateUnavailable = false;
    RoutineTemplate? template;
    String? templateWarning;
    final routineId = session.routineId;
    if (routineId != null) {
      setState(() => _preparingFinish = true);
      try {
        final templateResult = await ref
            .read(routineRepositoryProvider)
            .fetchTemplate(routineId);
        if (!mounted) {
          return;
        }

        switch (templateResult) {
          case Ok<RoutineTemplate>(value: final value):
            template = value;
          case Failure<RoutineTemplate>(error: final error):
            if (error is ValidationError) {
              templateUnavailable = true;
              templateWarning =
                  'La plantilla ya no existe. Puedes guardar el entrenamiento '
                  'solo en tu historial.';
            } else {
              templateWarning =
                  'No pudimos cargar la plantilla. La opción de actualizar '
                  'solo los valores está seleccionada por seguridad.';
            }
        }
      } catch (_) {
        if (!mounted) {
          return;
        }
        templateWarning =
            'No pudimos cargar la plantilla. La opción de actualizar solo los '
            'valores está seleccionada por seguridad.';
      } finally {
        if (mounted) {
          setState(() => _preparingFinish = false);
        }
      }
    }

    if (!mounted) {
      return;
    }

    // La sesión pudo cambiar durante la consulta de la plantilla (series
    // completadas o ejercicios agregados). El resumen debe mostrar lo último.
    final latest = ref.read(workoutProvider).value;
    if (latest == null) {
      return;
    }

    // Unchecking the last completed set while the template was loading must
    // not open the summary for an empty session.
    if (WorkoutChangeDetector.isEmpty(latest)) {
      await _finishWithoutCompletedSets(latest);
      return;
    }

    if (template != null) {
      hasStructuralChanges = WorkoutChangeDetector.hasStructuralChanges(
        latest,
        template,
      );
    }

    final result = await showModalBottomSheet<FinishResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      // El sheet decide cuándo cerrarse: la barra/arrastre no puede perder un
      // guardado en curso ni su navegación posterior.
      isDismissible: false,
      enableDrag: false,
      builder: (context) => FractionallySizedBox(
        heightFactor: 0.94,
        child: FinishSummarySheet(
          session: latest,
          unit: unit,
          hasStructuralChanges: hasStructuralChanges,
          templateWarning: templateWarning,
          templateUnavailable: templateUnavailable,
          onSave: (choice, templateTitle) => ref
              .read(workoutProvider.notifier)
              .finish(
                choice: choice,
                templateTitle: templateTitle,
                detachTemplate:
                    templateUnavailable && choice == FinishChoice.saveValues,
              ),
        ),
      ),
    );

    if (result == null || !mounted) {
      return;
    }

    await _afterSaved(result);
  }

  /// Handles a session with zero completed sets.
  ///
  /// Only a freestyle session may offer "Guardar como plantilla"; a session
  /// started from a template must never create a new template from it.
  Future<void> _finishWithoutCompletedSets(ActiveSession session) async {
    if (session.exercises.isEmpty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Sesión vacía'),
          content: const Text(
            'No hay ejercicios en esta sesión. Agrega al menos uno o '
            'descarta el entrenamiento.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Continuar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Descartar'),
            ),
          ],
        ),
      );
      if (discard == true && mounted) {
        await _discardAndExit();
      }
      return;
    }

    if (session.routineId != null) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Sesión sin series completadas'),
          content: const Text(
            'No completaste ninguna serie. La plantilla no se actualizará y '
            'la sesión no se guardará en el historial.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Continuar entrenando'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Descartar'),
            ),
          ],
        ),
      );
      if (discard == true && mounted) {
        await _discardAndExit();
      }
      return;
    }

    final action = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sesión sin series completadas'),
        content: const Text(
          'No completaste ninguna serie. Puedes guardar la estructura '
          'como plantilla o descartar la sesión.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop('continue'),
            child: const Text('Continuar entrenando'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop('discard'),
            child: const Text('Descartar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop('template'),
            child: const Text('Guardar como plantilla'),
          ),
        ],
      ),
    );

    if (!mounted) {
      return;
    }

    if (action == 'discard') {
      await _discardAndExit();
    } else if (action == 'template') {
      final title = await _promptTemplateTitle(session.title);
      if (title == null || !mounted) {
        return;
      }
      await _saveChoice(FinishChoice.saveAsTemplate, templateTitle: title);
    }
  }

  Future<void> _saveChoice(FinishChoice choice, {String? templateTitle}) async {
    final result = await ref
        .read(workoutProvider.notifier)
        .finish(choice: choice, templateTitle: templateTitle);
    if (!mounted) {
      return;
    }

    switch (result) {
      case Ok<FinishResult>(value: final value):
        await _afterSaved(value);
      case Failure<FinishResult>(error: final error):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _afterSaved(FinishResult result) async {
    final profile = ref.read(sessionProvider).profile;
    if (profile != null) {
      try {
        await ref.read(homeInsightsCacheProvider).clear(profile.id);
      } catch (_) {
        // La caché local es opcional; no debe bloquear la navegación.
      }
    }
    ref.invalidate(homeInsightsControllerProvider);

    if (!mounted) {
      return;
    }

    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Entrenamiento guardado'),
        action: SnackBarAction(
          label: 'Ver resumen',
          onPressed: () {
            final sessionId = result.sessionId;
            if (sessionId == null) {
              router.go('/history');
            } else {
              router.push('/history/$sessionId');
            }
          },
        ),
      ),
    );
    router.go('/home');
  }

  Widget _guardBack(Widget child) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          return;
        }
        if (_reordering) {
          _exitReorder();
          return;
        }
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/home');
        }
      },
      child: child,
    );
  }

  void _enterReorder() {
    HapticFeedback.mediumImpact();
    setState(() => _reordering = true);
  }

  void _exitReorder() {
    setState(() => _reordering = false);
  }

  Future<void> _addExercise() async {
    final session = ref.read(workoutProvider).value;
    if (session == null) {
      return;
    }

    final selected = await showExercisePicker(
      context,
      excludedIds: session.exercises.map((item) => item.exerciseId).toSet(),
    );
    if (selected == null || !mounted) {
      return;
    }

    await ref.read(workoutProvider.notifier).addExercise(selected);
  }

  Future<void> _replaceExercise(ActiveExercise exercise) async {
    final session = ref.read(workoutProvider).value;
    if (session == null) {
      return;
    }

    final selected = await showExercisePicker(
      context,
      excludedIds: session.exercises.map((item) => item.exerciseId).toSet(),
    );
    if (selected == null || !mounted) {
      return;
    }

    final replaced = await ref
        .read(workoutProvider.notifier)
        .replaceExercise(exercise.exerciseId, selected);
    if (!replaced && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo reemplazar el ejercicio.')),
      );
    }
  }

  Future<void> _deleteExercise(ActiveExercise exercise) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar ejercicio'),
        content: Text(
          'Se quitará “${exercise.name}” del entrenamiento y sus series. '
          '¿Quieres continuar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('workout_delete_exercise_confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }

    final removed = await ref
        .read(workoutProvider.notifier)
        .removeExercise(exercise.exerciseId);
    if (!removed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo eliminar el ejercicio.')),
      );
    }
  }

  PreferredSizeWidget _appBarBorder() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(1),
      child: Container(height: 1, color: AppColors.border),
    );
  }

  PreferredSizeWidget _buildWorkoutAppBar(ActiveSession session) {
    return AppBar(
      leading: IconButton(
        key: const Key('workout_close'),
        onPressed: _preparingFinish ? null : () => _confirmDiscard(session),
        icon: const Icon(Icons.close_rounded),
        tooltip: 'Descartar entrenamiento',
      ),
      titleSpacing: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            session.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.title.copyWith(
              fontSize: 18,
              color: AppColors.text,
            ),
          ),
          _WorkoutElapsedClock(startedAtMs: session.startedAtMs, nowMs: _nowMs),
        ],
      ),
      actions: [
        IconButton(
          key: const Key('workout_finish'),
          onPressed: _preparingFinish ? null : _finish,
          icon: _preparingFinish
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check_rounded),
          tooltip: 'Finalizar entrenamiento',
        ),
        const SizedBox(width: AppSpacing.xs),
      ],
      bottom: _appBarBorder(),
    );
  }

  PreferredSizeWidget _buildReorderAppBar() {
    return AppBar(
      leading: IconButton(
        key: const Key('workout_reorder_close'),
        onPressed: _exitReorder,
        icon: const Icon(Icons.arrow_back_rounded),
        tooltip: 'Volver',
      ),
      titleSpacing: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Ordenar ejercicios',
            style: AppTypography.title.copyWith(
              fontSize: 18,
              color: AppColors.text,
            ),
          ),
          Text(
            'Arrastra para ordenar',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('workout_reorder_done'),
          onPressed: _exitReorder,
          child: Text(
            'Listo',
            style: AppTypography.button.copyWith(color: AppColors.sky),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
      ],
      bottom: _appBarBorder(),
    );
  }

  Widget _buildNormalBody(
    ActiveSession session,
    WeightUnit unit,
    ({String exerciseId, ActiveSet set})? activeRest,
  ) {
    final permission = ref.watch(notificationPermissionProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (permission == false) const _NotificationPermissionNotice(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              24,
            ),
            itemCount: session.exercises.isEmpty
                ? 2
                : session.exercises.length + 1,
            itemBuilder: (context, index) {
              if (session.exercises.isEmpty) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.lg,
                    ),
                    child: Text(
                      'Agrega un ejercicio para comenzar.',
                      textAlign: TextAlign.center,
                      style: AppTypography.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                }
                return _buildAddExerciseButton();
              }

              if (index == session.exercises.length) {
                return _buildAddExerciseButton();
              }

              final exercise = session.exercises[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: WorkoutExerciseCard(
                  key: ValueKey(exercise.exerciseId),
                  exercise: exercise,
                  unit: unit,
                  nowMs: _nowMs,
                  onNameLongPress: _enterReorder,
                  onReorder: _enterReorder,
                  onReplaceExercise: () => _replaceExercise(exercise),
                  onDeleteExercise: () => _deleteExercise(exercise),
                  onAddSet: () => ref
                      .read(workoutProvider.notifier)
                      .addSet(exercise.exerciseId),
                  onUpdate: (set) => ref
                      .read(workoutProvider.notifier)
                      .updateSet(exercise.exerciseId, set.setNumber, set),
                  onToggle: (setNumber, completed) => ref
                      .read(workoutProvider.notifier)
                      .toggleSet(exercise.exerciseId, setNumber, completed),
                  onDeleteSet: (clientSetId) => ref
                      .read(workoutProvider.notifier)
                      .removeSet(exercise.exerciseId, clientSetId),
                  onAdjustRest: (setNumber, delta) => ref
                      .read(workoutProvider.notifier)
                      .adjustRest(exercise.exerciseId, setNumber, delta),
                  onSkipRest: (setNumber) => ref
                      .read(workoutProvider.notifier)
                      .skipRest(exercise.exerciseId, setNumber),
                  activeRestSetNumber:
                      activeRest?.exerciseId == exercise.exerciseId
                      ? activeRest!.set.setNumber
                      : null,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildReorderBody(ActiveSession session) {
    return ReorderableListView.builder(
      key: const Key('workout_reorder_list'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        24,
      ),
      buildDefaultDragHandles: false,
      itemCount: session.exercises.length,
      onReorderItem: (oldIndex, newIndex) => ref
          .read(workoutProvider.notifier)
          .reorderExercises(oldIndex, newIndex),
      itemBuilder: (context, index) {
        final exercise = session.exercises[index];
        return _ReorderExerciseRow(
          key: ValueKey('workout_reorder_row_${exercise.exerciseId}'),
          index: index,
          exerciseId: exercise.exerciseId,
          name: exercise.name,
        );
      },
    );
  }

  Widget _buildAddExerciseButton() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.xs,
          bottom: AppSpacing.md,
        ),
        child: TextButton.icon(
          key: const Key('workout_add_exercise'),
          onPressed: _preparingFinish ? null : _addExercise,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.sky,
            minimumSize: const Size(44, 44),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          icon: const Icon(Icons.add_rounded, size: 20),
          label: Text(
            'Agregar ejercicio',
            style: AppTypography.button.copyWith(color: AppColors.sky),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final workoutAsync = ref.watch(workoutProvider);
    final session = workoutAsync.value;
    final unit =
        ref.watch(sessionProvider).profile?.preferredUnit ?? WeightUnit.kg;

    if (workoutAsync.isLoading && session == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (session == null) {
      return _guardBack(
        Scaffold(
          appBar: AppBar(title: const Text('Entrenamiento')),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('No hay una sesión activa.'),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton(
                    onPressed: () => context.go('/workout/start'),
                    child: const Text('Iniciar entrenamiento'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final activeRest = _activeRest(
      session,
      DateTime.now().millisecondsSinceEpoch,
    );

    return _guardBack(
      Scaffold(
        appBar: _reordering
            ? _buildReorderAppBar()
            : _buildWorkoutAppBar(session),
        body: _reordering
            ? _buildReorderBody(session)
            : _buildNormalBody(session, unit, activeRest),
      ),
    );
  }
}

/// Isolated so the one-second workout tick only rebuilds the clock text.
class _WorkoutElapsedClock extends StatelessWidget {
  const _WorkoutElapsedClock({required this.startedAtMs, required this.nowMs});

  final int startedAtMs;
  final ValueListenable<int> nowMs;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: nowMs,
      builder: (context, currentMs, _) => Text(
        formatElapsedClock(elapsedSecondsAt(startedAtMs, currentMs)),
        style: AppTypography.caption.copyWith(
          color: AppColors.textSecondary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _NotificationPermissionNotice extends StatelessWidget {
  const _NotificationPermissionNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('notification_permission_notice'),
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        0,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.notifications_off_outlined,
            size: 18,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              'Activa las notificaciones para ver el entrenamiento en '
              'pantalla bloqueada.',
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

class _ReorderExerciseRow extends StatelessWidget {
  const _ReorderExerciseRow({
    super.key,
    required this.index,
    required this.exerciseId,
    required this.name,
  });

  final int index;
  final String exerciseId;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title.copyWith(
                    fontSize: 16,
                    color: AppColors.text,
                  ),
                ),
              ),
              ReorderableDragStartListener(
                index: index,
                child: SizedBox(
                  key: Key('workout_reorder_handle_$exerciseId'),
                  width: 44,
                  height: 44,
                  child: const Icon(
                    Icons.drag_indicator_rounded,
                    size: 22,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
