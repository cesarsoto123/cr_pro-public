import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/notification_providers.dart';
import '../features/auth/presentation/session_controller.dart';
import '../features/coach/data/coach_providers.dart';
import '../features/exercises/data/exercise_providers.dart';
import '../features/exercises/presentation/catalog_controller.dart';
import '../features/history/data/history_providers.dart';
import '../features/home/data/home_providers.dart';
import '../features/home/presentation/home_controller.dart';
import '../features/routines/presentation/template_list_controller.dart';
import '../features/workout/data/exercise_bests_providers.dart';
import '../features/workout/data/workout_providers.dart';
import '../features/workout/presentation/workout_controller.dart';

bool _isCurrentUser(WidgetRef ref, String userId) =>
    ref.read(sessionProvider).profile?.id == userId;

/// Claims a legacy active session or discards one owned by another account.
Future<void> enforceActiveSessionOwner(WidgetRef ref, String? userId) async {
  if (userId == null) {
    return;
  }

  final repository = ref.read(activeSessionRepositoryProvider);
  final session = await repository.load();
  if (session == null || !_isCurrentUser(ref, userId)) {
    return;
  }

  if (session.userId == null) {
    try {
      await repository.save(session.copyWith(userId: userId));
    } catch (_) {
      // The session still belongs to this first owner in memory.
    }
    if (!_isCurrentUser(ref, userId)) {
      // An explicit sign-out raced the claim, so undo the write that would
      // resurrect the session for the next account. A transient loss keeps it.
      if (ref.read(sessionProvider).explicitSignOut) {
        try {
          await ref
              .read(workoutRuntimeStoreProvider)
              .markClosed(session.clientSessionId);
          await repository.clear();
        } catch (_) {
          // Best effort.
        }
      }
      return;
    }
    // The controller may have loaded the unowned snapshot before the claim;
    // reload it so subsequent saves keep the owner.
    ref.invalidate(workoutProvider);
    return;
  }

  if (session.userId == userId) {
    return;
  }

  if (!_isCurrentUser(ref, userId)) {
    // Do not delete another owner's session if this account left meanwhile.
    return;
  }

  try {
    await ref
        .read(workoutRuntimeStoreProvider)
        .markClosed(session.clientSessionId);
    await repository.clear();
  } catch (_) {
    // Best effort; the provider invalidation hides it anyway.
  }
  try {
    await ref.read(notificationSchedulerProvider).cancelAll();
  } catch (_) {
    // Notifications are optional.
  }
  ref.invalidate(workoutProvider);
}

/// Clears per-user state when the session ends so a later account never sees
/// the previous owner's history, progress, templates or active workout.
Future<void> clearUserScopedState(
  WidgetRef ref, {
  String? userId,
  bool clearActiveSession = true,
}) async {
  if (clearActiveSession) {
    try {
      final session = await ref.read(activeSessionRepositoryProvider).load();
      if (session != null) {
        await ref
            .read(workoutRuntimeStoreProvider)
            .markClosed(session.clientSessionId);
      }
    } catch (_) {
      // Best effort: the UI is already leaving the authenticated area.
    }
    try {
      await ref.read(activeSessionRepositoryProvider).clear();
    } catch (_) {
      // Best effort: the UI is already leaving the authenticated area.
    }
    try {
      await ref.read(notificationSchedulerProvider).cancelAll();
    } catch (_) {
      // Notifications are optional for state hygiene.
    }
  }
  try {
    ref.read(notificationTapProvider.notifier).clear();
  } catch (_) {
    // A stale notification payload must never navigate the next account.
  }
  try {
    await ref.read(catalogCacheProvider).clear();
  } catch (_) {
    // The local cache is optional.
  }
  try {
    await ref.read(ghostCacheProvider).clear();
  } catch (_) {
    // The local cache is optional.
  }
  if (userId != null) {
    try {
      await ref.read(homeInsightsCacheProvider).clear(userId);
    } catch (_) {
      // The local cache is optional.
    }
  }

  ref.invalidate(coachClientsProvider);
  ref.invalidate(workoutProvider);
  ref.invalidate(historyListProvider);
  ref.invalidate(historyDetailProvider);
  ref.invalidate(trainedExercisesProvider);
  ref.invalidate(progressProvider);
  ref.invalidate(sessionComparisonProvider);
  ref.invalidate(templateListProvider);
  ref.invalidate(catalogProvider);
  ref.invalidate(ghostProvider);
  ref.invalidate(exerciseBestsProvider);
  ref.invalidate(homeInsightsControllerProvider);
}
