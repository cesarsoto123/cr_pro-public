import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/supabase_client_provider.dart';
import '../../../core/result/result.dart';
import '../domain/coach_models.dart';
import '../domain/coach_repository.dart';
import 'supabase_coach_repository.dart';

final coachRepositoryProvider = Provider<CoachRepository>((ref) {
  return SupabaseCoachRepository(ref.watch(supabaseClientProvider));
});

final coachClientsProvider = FutureProvider<List<CoachClient>>((ref) async {
  final result = await ref.watch(coachRepositoryProvider).fetchClients();
  return switch (result) {
    Ok(value: final clients) => clients,
    Failure(error: final error) => throw error,
  };
});
