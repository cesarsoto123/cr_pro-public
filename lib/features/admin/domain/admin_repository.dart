import '../../../core/result/result.dart';
import '../../auth/domain/user_role.dart';
import '../../exercises/domain/exercise.dart';
import '../../exercises/domain/muscle_group.dart';
import 'admin_models.dart';

abstract interface class AdminRepository {
  Future<Result<List<Exercise>>> fetchGlobalExercises();

  Future<Result<Exercise>> createGlobalExercise({
    required String name,
    required MuscleGroup muscleGroup,
  });

  Future<Result<Exercise>> updateGlobalExercise({
    required String id,
    required String name,
    required MuscleGroup muscleGroup,
  });

  Future<Result<Exercise>> setExerciseActive({
    required String id,
    required bool active,
  });

  Future<Result<List<AdminUser>>> fetchUsers();

  Future<Result<bool>> setUserRole({
    required String userId,
    required UserRole role,
  });

  Future<Result<bool>> setUserActive({
    required String userId,
    required bool active,
  });

  Future<Result<List<CoachClientLink>>> fetchLinks();

  Future<Result<bool>> assignCoachClient({
    required String coachId,
    required String clientId,
  });

  Future<Result<bool>> removeCoachClient({
    required String coachId,
    required String clientId,
  });
}
