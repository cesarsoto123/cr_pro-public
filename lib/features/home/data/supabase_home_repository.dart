import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../history/data/history_mapper.dart';
import '../../routines/domain/routine_repository.dart';
import '../../routines/domain/routine_template_summary.dart';
import '../domain/home_insights.dart';
import '../domain/home_insights_calculator.dart';
import '../domain/home_repository.dart';

class SupabaseHomeRepository implements HomeRepository {
  SupabaseHomeRepository(this._client, this._routineRepository);

  static const String _sessionSelect =
      'id, session_title, routine_id, start_time, end_time, duration_seconds, '
      'workout_logs!inner(exercise_id, set_number, weight_kg, reps_completed, '
      'rir_actual, rest_seconds_taken, completed_at, exercises(name))';

  final SupabaseClient _client;
  final RoutineRepository _routineRepository;

  @override
  Future<Result<HomeInsights>> fetchInsights({
    required String userId,
    required int weeklyGoal,
    required DateTime now,
    bool forceRefresh = false,
  }) async {
    try {
      // Ambas consultas arrancan antes de esperar a ninguna: se ejecutan en
      // paralelo. `workout_logs!inner` limita el top 200 a sesiones con logs.
      final results = await Future.wait<Object?>([
        _fetchSessions(userId),
        _routineRepository.fetchTemplates(),
      ]);

      final sessions = (results[0] as List<Map<String, dynamic>>)
          .map(HistoryMapper.detailFromMap)
          .where((session) => session.logs.isNotEmpty)
          .toList();

      final templatesResult =
          results[1] as Result<List<RoutineTemplateSummary>>;
      if (templatesResult is Failure<List<RoutineTemplateSummary>>) {
        return Failure(templatesResult.error);
      }

      final templates =
          (templatesResult as Ok<List<RoutineTemplateSummary>>).value;

      return Ok(
        HomeInsightsCalculator.calculate(
          sessions: sessions,
          templates: templates,
          weeklyGoal: weeklyGoal,
          now: now,
        ),
      );
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  Future<List<Map<String, dynamic>>> _fetchSessions(String userId) async {
    final response = await _client
        .from('workout_sessions')
        .select(_sessionSelect)
        .not('end_time', 'is', null)
        .eq('user_id', userId)
        .order('start_time', ascending: false)
        .limit(200);

    return (response as List<dynamic>).cast<Map<String, dynamic>>();
  }
}
