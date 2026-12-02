import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/supabase_client_provider.dart';
import '../domain/finish_repository.dart';
import 'supabase_finish_repository.dart';

final finishRepositoryProvider = Provider<FinishRepository>((ref) {
  return SupabaseFinishRepository(ref.watch(supabaseClientProvider));
});
