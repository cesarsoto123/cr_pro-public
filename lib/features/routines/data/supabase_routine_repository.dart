import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../domain/routine_exercise.dart';
import '../domain/routine_repository.dart';
import '../domain/routine_template.dart';
import '../domain/routine_template_summary.dart';
import '../domain/routine_validators.dart';
import 'routine_mapper.dart';

class SupabaseRoutineRepository implements RoutineRepository {
  SupabaseRoutineRepository(this._client);

  static const String _templateSelect =
      'id, title, updated_at, '
      'routine_exercises(id, exercise_id, sort_order, '
      'exercises(name), '
      'routine_target_sets(id, set_number, target_weight_kg, '
      'target_reps, target_rir, rest_seconds))';

  final SupabaseClient _client;

  @override
  Future<Result<List<RoutineTemplateSummary>>> fetchTemplates() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        return const Failure(AuthError('No autenticado.'));
      }

      final response = await _client
          .from('routine_templates')
          .select(
            'id, title, updated_at, '
            'routine_exercises(sort_order, exercises(name))',
          )
          .eq('user_id', userId)
          .order('updated_at', ascending: false);

      final templates = (response as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(RoutineMapper.summaryFromMap)
          .toList();

      return Ok(templates);
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<RoutineTemplate>> fetchTemplate(String id) async {
    try {
      final response = await _client
          .from('routine_templates')
          .select(_templateSelect)
          .eq('id', id)
          .maybeSingle();

      if (response == null) {
        return const Failure(ValidationError('No se encontró la plantilla.'));
      }

      return Ok(RoutineMapper.templateFromMap(response));
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<String>> saveTemplate({
    String? templateId,
    required String title,
    required List<RoutineExercise> exercises,
  }) async {
    try {
      final payload = RoutineDraft(
        title: title,
        exercises: exercises,
      ).toRpcPayload();

      final response = await _client.rpc(
        'save_routine_template',
        params: {
          'p_template_id': templateId,
          'p_title': title.trim(),
          'p_exercises': payload,
        },
      );

      if (response is String && response.isNotEmpty) {
        return Ok(response);
      }

      return const Failure(UnexpectedError('No se pudo guardar la plantilla.'));
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<bool>> deleteTemplate(String id) async {
    try {
      final response = await _client
          .from('routine_templates')
          .delete()
          .eq('id', id)
          .select('id');

      if ((response as List<dynamic>).isEmpty) {
        return const Failure(
          PermissionError('No puedes eliminar esta plantilla.'),
        );
      }

      return const Ok(true);
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }
}
