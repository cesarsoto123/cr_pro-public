import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/active_session_hive.dart';
import '../../../core/services/notification_providers.dart';
import '../domain/workout_models.dart';
import '../domain/workout_progress.dart';
import '../presentation/workout_controller.dart';
import 'workout_notification_sync.dart';
import 'workout_providers.dart';

/// Keeps the lock-screen cards in sync with the active workout.
///
/// It reacts to the workout state, to writes made by the notification action
/// isolate (`repository.changes`) and to the app lifecycle.
class WorkoutNotificationCoordinator {
  WorkoutNotificationCoordinator(this._ref);

  final Ref _ref;

  AppLifecycleListener? _lifecycle;
  StreamSubscription<void>? _changes;
  RestRef? _lastRest;
  bool _started = false;

  void start() {
    if (_started) {
      return;
    }
    _started = true;

    _changes = _ref
        .read(activeSessionRepositoryProvider)
        .changes
        .listen((_) => unawaited(_onExternalChange()));

    _lifecycle = AppLifecycleListener(
      onPause: () => unawaited(_onPause()),
      onResume: () => unawaited(_onResume()),
      onDetach: () => unawaited(_onPause()),
    );

    _ref.listen<AsyncValue<ActiveSession?>>(workoutProvider, (_, next) {
      unawaited(_sync(next.value));
    });

    unawaited(_onStart());
  }

  Future<void> _onStart() async {
    try {
      await _ref
          .read(workoutRuntimeStoreProvider)
          .setForeground(_isForeground());
      await _sync(_ref.read(workoutProvider).value);
      await _scheduleActiveRest();
    } catch (_) {
      // Notifications are best-effort; the workout itself must keep working.
    }
  }

  Future<void> _onPause() async {
    try {
      await _ref.read(workoutRuntimeStoreProvider).setForeground(false);

      final session = _ref.read(workoutProvider).value;
      await _scheduleActiveRest();
      await _sync(session);
    } catch (_) {
      // Notifications are best-effort; the workout itself must keep working.
    }
  }

  Future<void> _onResume() async {
    try {
      await _ref.read(workoutRuntimeStoreProvider).setForeground(true);

      await _ref.read(workoutProvider.notifier).reloadFromStorage();
      await _sync(_ref.read(workoutProvider).value);
      // Re-arm the cues after a process restart too. Both alerts use stable
      // ids, so replacing an existing schedule is harmless.
      await _scheduleActiveRest();
    } catch (_) {
      // Notifications are best-effort; the workout itself must keep working.
    }
  }

  /// Schedules the 3-2-1 alert and the end-of-rest bell for the active rest.
  ///
  /// They are deliberately not cancelled on resume: the same notifications
  /// must reach the user while the app is open.
  Future<void> _scheduleActiveRest() async {
    final session =
        _ref.read(workoutProvider).value ??
        await _ref.read(workoutProvider.future);
    final rest = session == null
        ? null
        : activeRestAt(session, DateTime.now().millisecondsSinceEpoch);
    if (session == null || rest == null) {
      return;
    }

    final scheduler = _ref.read(notificationSchedulerProvider);
    await scheduler.scheduleRestTimer(
      sessionId: session.clientSessionId,
      exerciseId: rest.exercise.exerciseId,
      setNumber: rest.set.setNumber,
      endsAtMs: rest.set.restEndsAtMs!,
    );
    await scheduler.scheduleRestCountdownAlert(
      sessionId: session.clientSessionId,
      exerciseId: rest.exercise.exerciseId,
      setNumber: rest.set.setNumber,
      endsAtMs: rest.set.restEndsAtMs!,
      body: '${rest.exercise.name} · serie ${rest.set.setNumber}',
    );
  }

  Future<void> _onExternalChange() async {
    try {
      await _ref.read(workoutProvider.notifier).reloadFromStorage();
      await _sync(_ref.read(workoutProvider).value);
    } catch (_) {
      // Notifications are best-effort; the workout itself must keep working.
    }
  }

  Future<void> _sync(ActiveSession? session) async {
    try {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final previous = _lastRest;
      final rest = session == null ? null : activeRestAt(session, nowMs);
      _lastRest = rest == null
          ? null
          : RestRef(
              exerciseId: rest.exercise.exerciseId,
              setNumber: rest.set.setNumber,
            );

      await syncWorkoutNotifications(
        session: session,
        scheduler: _ref.read(notificationSchedulerProvider),
        hiveDir: ActiveSessionHive.directory ?? '',
        nowMs: nowMs,
        previousRest: rest == null ? previous : null,
      );
    } catch (_) {
      // Notifications are best-effort; the workout itself must keep working.
    }
  }

  bool _isForeground() {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }

  void dispose() {
    _changes?.cancel();
    _lifecycle?.dispose();
  }
}
