import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/supabase_client_provider.dart';
import '../domain/routine_repository.dart';
import 'supabase_routine_repository.dart';

final routineRepositoryProvider = Provider<RoutineRepository>((ref) {
  return SupabaseRoutineRepository(ref.watch(supabaseClientProvider));
});
