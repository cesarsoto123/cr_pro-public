import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/data/supabase_client_provider.dart';
import '../domain/auth_repository.dart';
import 'supabase_auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return SupabaseAuthRepository(ref.watch(supabaseClientProvider));
});
