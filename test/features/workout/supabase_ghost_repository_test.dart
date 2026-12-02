import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/features/workout/data/ghost_cache.dart';
import 'package:cr_pro/features/workout/data/supabase_ghost_repository.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('si el RPC falla y hay caché, devuelve la caché', () async {
    final cached = [
      const GhostSet(setNumber: 1, weightKg: 60, reps: 8, rir: 2),
    ];
    final repository = SupabaseGhostRepository(
      _FailingSupabaseClient(),
      _StubGhostCache(cached),
    );

    final result = await repository.fetchLastLogs('e1');

    expect(result, isA<Ok<List<GhostSet>>>());
    expect((result as Ok<List<GhostSet>>).value, same(cached));
  });
}

class _FailingSupabaseClient extends SupabaseClient {
  _FailingSupabaseClient() : super('https://example.supabase.co', 'test-key');

  @override
  PostgrestFilterBuilder<T> rpc<T>(
    String fn, {
    Map<String, dynamic>? params,
    get = false,
  }) {
    throw Exception('RPC failed');
  }
}

class _StubGhostCache extends GhostCache {
  _StubGhostCache(this.cached) : super(null);

  final List<GhostSet>? cached;

  @override
  List<GhostSet>? read(String exerciseId) => cached;

  @override
  Future<void> write(String exerciseId, List<GhostSet> sets) async {}
}
