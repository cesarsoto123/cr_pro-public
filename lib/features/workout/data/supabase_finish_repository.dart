import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../domain/finish_models.dart';
import '../domain/finish_repository.dart';

class SupabaseFinishRepository implements FinishRepository {
  SupabaseFinishRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<FinishResult>> finish(FinishRequest request) async {
    final session = request.session;
    final endMs = DateTime.now().millisecondsSinceEpoch;
    final duration = ((endMs - session.startedAtMs) / 1000).floor();

    try {
      final response = await _client.rpc(
        'finish_workout_session_v2',
        params: {
          'p_client_session_id': session.clientSessionId,
          'p_session_title': session.title,
          'p_routine_id': request.routineId,
          'p_start_time': DateTime.fromMillisecondsSinceEpoch(
            session.startedAtMs,
          ).toUtc().toIso8601String(),
          'p_end_time': DateTime.fromMillisecondsSinceEpoch(endMs)
              .toUtc()
              .toIso8601String(),
          'p_duration_seconds': duration < 0 ? 0 : duration,
          'p_logs': request.logs,
          'p_template_mode': request.templateMode,
          'p_template_title': request.templateTitle,
          'p_structure': request.structure,
        },
      );

      if (response is List && response.isNotEmpty) {
        final map = Map<String, dynamic>.from(response.first as Map);
        return Ok(
          FinishResult(
            sessionId: map['session_id'] as String?,
            templateId: map['template_id'] as String?,
          ),
        );
      }

      return const Failure(UnexpectedError('No se pudo finalizar la sesión.'));
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }
}
