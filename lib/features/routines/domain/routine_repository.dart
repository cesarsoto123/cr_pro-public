import '../../../core/result/result.dart';
import 'routine_exercise.dart';
import 'routine_template.dart';
import 'routine_template_summary.dart';

abstract interface class RoutineRepository {
  Future<Result<List<RoutineTemplateSummary>>> fetchTemplates();

  Future<Result<RoutineTemplate>> fetchTemplate(String id);

  Future<Result<String>> saveTemplate({
    String? templateId,
    required String title,
    required List<RoutineExercise> exercises,
  });

  Future<Result<bool>> deleteTemplate(String id);
}
