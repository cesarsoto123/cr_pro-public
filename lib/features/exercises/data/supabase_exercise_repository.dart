import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/errors/supabase_error_mapper.dart';
import '../../../core/result/result.dart';
import '../domain/catalog_data.dart';
import '../domain/exercise.dart';
import '../domain/exercise_repository.dart';
import '../domain/muscle_group.dart';
import 'catalog_cache.dart';
import 'exercise_mapper.dart';

class SupabaseExerciseRepository implements ExerciseRepository {
  SupabaseExerciseRepository(this._client, this._cache);

  static const String _columns = 'id, name, muscle_group, is_custom, is_active';

  final SupabaseClient _client;
  final CatalogCache _cache;

  @override
  Future<Result<CatalogData>> fetchExercises() async {
    try {
      final response = await _client
          .from('exercises')
          .select(_columns)
          .eq('is_active', true)
          .order('name');

      final exercises = (response as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(ExerciseMapper.fromMap)
          .toList();

      try {
        await _cache.write(exercises);
      } catch (_) {
        // La caché no debe bloquear la carga desde red.
      }

      return Ok(CatalogData(exercises: exercises, fromCache: false));
    } catch (error) {
      final cached = _cache.read();
      if (cached != null) {
        return Ok(CatalogData(exercises: cached, fromCache: true));
      }
      return Failure(SupabaseErrorMapper.map(error));
    }
  }

  @override
  Future<Result<Exercise>> createCustomExercise({
    required String name,
    required MuscleGroup muscleGroup,
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      return const Failure(AuthError('No hay una sesión activa.'));
    }

    try {
      final data = await _client
          .from('exercises')
          .insert({
            'created_by': userId,
            'name': name.trim(),
            'muscle_group': muscleGroup.dbValue,
            'is_custom': true,
            'is_active': true,
          })
          .select(_columns)
          .single();

      return Ok(ExerciseMapper.fromMap(data));
    } catch (error) {
      return Failure(
        SupabaseErrorMapper.map(
          error,
          duplicateMessage: 'Ya existe un ejercicio con ese nombre.',
        ),
      );
    }
  }

  @override
  Future<Result<Exercise>> updateCustomExercise({
    required String id,
    required String name,
    required MuscleGroup muscleGroup,
  }) async {
    try {
      final data = await _client
          .from('exercises')
          .update({'name': name.trim(), 'muscle_group': muscleGroup.dbValue})
          .eq('id', id)
          .select(_columns)
          .maybeSingle();

      if (data == null) {
        return const Failure(
          PermissionError('No puedes modificar este ejercicio.'),
        );
      }

      return Ok(ExerciseMapper.fromMap(data));
    } catch (error) {
      return Failure(
        SupabaseErrorMapper.map(
          error,
          duplicateMessage: 'Ya existe un ejercicio con ese nombre.',
        ),
      );
    }
  }

  @override
  Future<Result<Exercise>> deactivateExercise(String id) async {
    try {
      final data = await _client
          .from('exercises')
          .update({'is_active': false})
          .eq('id', id)
          .select(_columns)
          .maybeSingle();

      if (data == null) {
        return const Failure(
          PermissionError('No puedes desactivar este ejercicio.'),
        );
      }

      return Ok(ExerciseMapper.fromMap(data));
    } catch (error) {
      return Failure(SupabaseErrorMapper.map(error));
    }
  }
}
