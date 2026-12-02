import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../../auth/domain/user_role.dart';
import '../../exercises/data/exercise_mapper.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/domain/muscle_group.dart';
import '../domain/admin_models.dart';
import '../domain/admin_repository.dart';

class SupabaseAdminRepository implements AdminRepository {
  SupabaseAdminRepository(this._client);

  static const String _exerciseColumns =
      'id, name, muscle_group, is_custom, is_active';

  final SupabaseClient _client;

  @override
  Future<Result<List<Exercise>>> fetchGlobalExercises() async {
    try {
      final response = await _client
          .from('exercises')
          .select(_exerciseColumns)
          .isFilter('created_by', null)
          .order('name');

      return Ok(
        (response as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .map(ExerciseMapper.fromMap)
            .toList(),
      );
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<Exercise>> createGlobalExercise({
    required String name,
    required MuscleGroup muscleGroup,
  }) async {
    try {
      final data = await _client
          .from('exercises')
          .insert({
            'created_by': null,
            'name': name.trim(),
            'muscle_group': muscleGroup.dbValue,
            'is_custom': false,
            'is_active': true,
          })
          .select(_exerciseColumns)
          .single();

      return Ok(ExerciseMapper.fromMap(data));
    } catch (error) {
      return Failure(
        SupabaseErrorMapper.map(
          error,
          duplicateMessage: 'Ya existe un ejercicio global con ese nombre.',
        ),
      );
    }
  }

  @override
  Future<Result<Exercise>> updateGlobalExercise({
    required String id,
    required String name,
    required MuscleGroup muscleGroup,
  }) async {
    try {
      final data = await _client
          .from('exercises')
          .update({'name': name.trim(), 'muscle_group': muscleGroup.dbValue})
          .eq('id', id)
          .select(_exerciseColumns)
          .single();

      return Ok(ExerciseMapper.fromMap(data));
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<Exercise>> setExerciseActive({
    required String id,
    required bool active,
  }) async {
    try {
      final data = await _client
          .from('exercises')
          .update({'is_active': active})
          .eq('id', id)
          .select(_exerciseColumns)
          .single();

      return Ok(ExerciseMapper.fromMap(data));
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<List<AdminUser>>> fetchUsers() async {
    try {
      final response = await _client
          .from('users')
          .select('id, email, display_name, role, is_active')
          .order('display_name');

      return Ok(
        (response as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .map(AdminUser.fromMap)
            .toList(),
      );
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<bool>> setUserRole({
    required String userId,
    required UserRole role,
  }) async {
    try {
      await _client.rpc(
        'admin_set_user_role',
        params: {'p_user_id': userId, 'p_role': role.dbValue},
      );
      return const Ok(true);
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<bool>> setUserActive({
    required String userId,
    required bool active,
  }) async {
    try {
      await _client.rpc(
        'admin_set_user_active',
        params: {'p_user_id': userId, 'p_is_active': active},
      );
      return const Ok(true);
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<List<CoachClientLink>>> fetchLinks() async {
    try {
      final response = await _client
          .from('coach_clients')
          .select('coach_id, client_id');

      return Ok(
        (response as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .map(CoachClientLink.fromMap)
            .toList(),
      );
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<bool>> assignCoachClient({
    required String coachId,
    required String clientId,
  }) async {
    try {
      await _client.rpc(
        'assign_coach_client',
        params: {'p_coach_id': coachId, 'p_client_id': clientId},
      );
      return const Ok(true);
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<bool>> removeCoachClient({
    required String coachId,
    required String clientId,
  }) async {
    try {
      await _client.rpc(
        'remove_coach_client',
        params: {'p_coach_id': coachId, 'p_client_id': clientId},
      );
      return const Ok(true);
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }
}
