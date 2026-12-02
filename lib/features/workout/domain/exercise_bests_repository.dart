import '../../../core/result/result.dart';
import 'exercise_best.dart';

abstract interface class ExerciseBestsRepository {
  Future<Result<List<ExerciseBest>>> fetchBests(List<String> exerciseIds);
}
