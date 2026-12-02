import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../domain/history_models.dart';
import '../domain/history_repository.dart';
import '../domain/progress_models.dart';
import 'history_mapper.dart';
import 'progress_mapper.dart';

class SupabaseHistoryRepository implements HistoryRepository {
  SupabaseHistoryRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<List<WorkoutSessionSummary>>> fetchSessions({
    String? clientId,
  }) async {
    try {
      final userId = clientId ?? _client.auth.currentUser?.id;
      if (userId == null) {
        return const Failure(AuthError('No autenticado.'));
      }

      final response = await _client
          .from('workout_sessions')
          .select(
            'id, session_title, routine_id, start_time, end_time, '
            'duration_seconds, workout_logs(weight_kg, reps_completed)',
          )
          .not('end_time', 'is', null)
          .eq('user_id', userId)
          .order('start_time', ascending: false);

      final sessions = (response as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(HistoryMapper.summaryFromMap)
          .where((session) => session.setCount > 0)
          .toList();

      return Ok(sessions);
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<WorkoutSessionDetail>> fetchSession(String id) async {
    try {
      final response = await _client
          .from('workout_sessions')
          .select(
            'id, session_title, start_time, end_time, duration_seconds, '
            'workout_logs(exercise_id, set_number, weight_kg, '
            'reps_completed, rir_actual, rest_seconds_taken, completed_at, '
            'exercises(name))',
          )
          .eq('id', id)
          .maybeSingle();

      if (response == null) {
        return const Failure(ValidationError('No se encontró la sesión.'));
      }

      return Ok(HistoryMapper.detailFromMap(response));
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<List<ExerciseProgressPoint>>> fetchProgress(
    String exerciseId, {
    String? clientId,
  }) async {
    try {
      final userId = clientId ?? _client.auth.currentUser?.id;
      if (userId == null) {
        return const Failure(AuthError('No autenticado.'));
      }

      final response = await _client
          .from('workout_sessions')
          .select(
            'id, session_title, start_time, duration_seconds, '
            'workout_logs!inner(exercise_id, weight_kg, reps_completed)',
          )
          .not('end_time', 'is', null)
          .eq('workout_logs.exercise_id', exerciseId)
          .eq('user_id', userId)
          .order('start_time', ascending: false);

      final points = (response as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(HistoryMapper.progressFromMap)
          .toList();

      return Ok(points);
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<List<TrainedExerciseSummary>>> fetchTrainedExercises() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        return const Failure(AuthError('No autenticado.'));
      }

      final response = await _client
          .from('workout_sessions')
          .select(
            'start_time, '
            'workout_logs(exercise_id, weight_kg, reps_completed, '
            'exercises(name, muscle_group))',
          )
          .not('end_time', 'is', null)
          .eq('user_id', userId)
          .order('start_time', ascending: false)
          .limit(200);

      final rows = (response as List<dynamic>).cast<Map<String, dynamic>>();
      return Ok(ProgressMapper.trainedFromSessions(rows));
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<SessionComparison>> fetchSessionComparison(
    String sessionId,
  ) async {
    try {
      final WorkoutSessionDetail detail;
      switch (await fetchSession(sessionId)) {
        case Ok(value: final value):
          detail = value;
        case Failure(error: final error):
          return Failure(error);
      }

      final response = await _client.rpc(
        'get_session_comparison',
        params: {'p_session_id': sessionId},
      );
      final rows = response is List
          ? response.cast<Map<String, dynamic>>()
          : const <Map<String, dynamic>>[];

      return Ok(
        SessionComparison(
          detail: detail,
          previousBySet: ProgressMapper.comparisonFromRpc(rows),
        ),
      );
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }
}
