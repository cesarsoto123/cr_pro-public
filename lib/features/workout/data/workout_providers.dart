import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import '../../../core/data/supabase_client_provider.dart';
import '../../../core/result/result.dart';
import '../domain/workout_models.dart';
import '../domain/workout_repository.dart';
import 'ghost_cache.dart';
import 'hive_active_session_repository.dart';
import 'supabase_ghost_repository.dart';

final activeSessionRepositoryProvider = Provider<ActiveSessionRepository>((
  ref,
) {
  final box = Hive.isBoxOpen('active_session_v1')
      ? Hive.box<dynamic>('active_session_v1')
      : null;
  return HiveActiveSessionRepository(box);
});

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
