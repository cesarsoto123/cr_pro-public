import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import '../../../core/data/active_session_hive.dart';
import '../../../core/data/supabase_client_provider.dart';
import '../../../core/result/result.dart';
import '../domain/workout_models.dart';
import '../domain/workout_repository.dart';
import '../domain/workout_runtime_store.dart';
import 'ghost_cache.dart';
import 'isolated_hive_active_session_repository.dart';
import 'isolated_hive_workout_runtime_store.dart';
import 'supabase_ghost_repository.dart';

final activeSessionRepositoryProvider = Provider<ActiveSessionRepository>((
  ref,
) {
  return IsolatedHiveActiveSessionRepository(ActiveSessionHive.box);
});

final workoutRuntimeStoreProvider = Provider<WorkoutRuntimeStore>((ref) {
  return IsolatedHiveWorkoutRuntimeStore(ActiveSessionHive.box);
});

class NotificationPermissionController extends Notifier<bool?> {
  @override
  bool? build() => null;

  void set(bool value) {
    state = value;
  }
}

final notificationPermissionProvider =
    NotifierProvider<NotificationPermissionController, bool?>(
      NotificationPermissionController.new,
    );

final ghostCacheProvider = Provider<GhostCache>((ref) {
  final box = Hive.isBoxOpen('ghost_cache')
      ? Hive.box<dynamic>('ghost_cache')
      : null;
  return GhostCache(box);
});

final ghostRepositoryProvider = Provider<GhostRepository>((ref) {
  return SupabaseGhostRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(ghostCacheProvider),
  );
});

final ghostProvider = FutureProvider.family<List<GhostSet>, String>((
  ref,
  exerciseId,
) async {
  final result = await ref
      .watch(ghostRepositoryProvider)
      .fetchLastLogs(exerciseId);
  return switch (result) {
    Ok(value: final sets) => sets,
    Failure(error: final error) => throw error,
  };
});
