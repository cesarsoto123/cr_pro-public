import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../domain/coach_models.dart';
import '../domain/coach_repository.dart';

class SupabaseCoachRepository implements CoachRepository {
  SupabaseCoachRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<List<CoachClient>>> fetchClients() async {
    try {
      final response = await _client
          .from('coach_client_overview')
          .select(
            'client_id, display_name, email, last_workout_at, session_count',
          )
          .order('display_name');

      return Ok(
        (response as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .map(CoachClient.fromMap)
            .toList(),
      );
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }
}
