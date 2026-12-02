import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/supabase_client_provider.dart';
import '../../../core/result/result.dart';
import '../../exercises/domain/exercise.dart';
import '../domain/admin_models.dart';
import '../domain/admin_repository.dart';
import 'supabase_admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return SupabaseAdminRepository(ref.watch(supabaseClientProvider));
});

final adminGlobalExercisesProvider = FutureProvider<List<Exercise>>((
  ref,
) async {
  final result = await ref
      .watch(adminRepositoryProvider)
      .fetchGlobalExercises();
  return switch (result) {
    Ok(value: final exercises) => exercises,
    Failure(error: final error) => throw error,
  };
});

final adminUsersProvider = FutureProvider<List<AdminUser>>((ref) async {
  final result = await ref.watch(adminRepositoryProvider).fetchUsers();
  return switch (result) {
    Ok(value: final users) => users,
    Failure(error: final error) => throw error,
  };
});

final adminLinksProvider = FutureProvider<List<CoachClientLink>>((ref) async {
  final result = await ref.watch(adminRepositoryProvider).fetchLinks();
  return switch (result) {
    Ok(value: final links) => links,
    Failure(error: final error) => throw error,
  };
});
