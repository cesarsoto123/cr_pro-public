import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import '../../../core/data/supabase_client_provider.dart';
import '../domain/exercise_repository.dart';
import 'catalog_cache.dart';
import 'supabase_exercise_repository.dart';

final catalogCacheProvider = Provider<CatalogCache>((ref) {
  final box = Hive.isBoxOpen('catalog_cache')
      ? Hive.box<dynamic>('catalog_cache')
      : null;
  return CatalogCache(box);
});

final exerciseRepositoryProvider = Provider<ExerciseRepository>((ref) {
  return SupabaseExerciseRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(catalogCacheProvider),
  );
});
