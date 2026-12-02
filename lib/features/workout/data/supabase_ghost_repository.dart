import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../domain/workout_models.dart';
import '../domain/workout_repository.dart';
import 'ghost_cache.dart';

class SupabaseGhostRepository implements GhostRepository {
  SupabaseGhostRepository(this._client, this._cache);

  final SupabaseClient _client;
  final GhostCache _cache;

  @override
  Future<Result<List<GhostSet>>> fetchLastLogs(String exerciseId) async {
    try {
      final response = await _client.rpc(
        'get_last_exercise_logs',
        params: {'p_exercise_id': exerciseId},
      );

      final sets = <GhostSet>[];
      if (response is List) {
        for (final raw in response) {
          final map = Map<String, dynamic>.from(raw as Map);
          sets.add(
            GhostSet(
              setNumber: (map['set_number'] as num?)?.toInt() ?? 0,
              weightKg: (map['weight_kg'] as num?)?.toDouble() ?? 0,
              reps: (map['reps_completed'] as num?)?.toInt() ?? 0,
              rir: (map['rir_actual'] as num?)?.toInt(),
            ),
          );
        }
      }

      try {
        await _cache.write(exerciseId, sets);
      } catch (_) {
        // La caché no debe bloquear la consulta.
      }

      return Ok(sets);
    } catch (error) {
      final cached = _cache.read(exerciseId);
      if (cached != null) {
        return Ok(cached);
      }
      return Failure(SupabaseErrorMapper.map(error));
    }
  }
}
