import 'package:cr_pro/core/errors/app_error.dart';
import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/features/routines/domain/routine_exercise.dart';
import 'package:cr_pro/features/routines/domain/routine_repository.dart';
import 'package:cr_pro/features/routines/domain/routine_template.dart';
import 'package:cr_pro/features/routines/domain/routine_template_summary.dart';

class FakeRoutineRepository implements RoutineRepository {
  FakeRoutineRepository({List<RoutineTemplate>? templates})
    : templates = templates ?? [];

  List<RoutineTemplate> templates;
  int _nextId = 1;

  @override
  Future<Result<List<RoutineTemplateSummary>>> fetchTemplates() async {
    final sorted = [...templates]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return Ok([
      for (final template in sorted)
        RoutineTemplateSummary(
          id: template.id,
          title: template.title,
          exerciseCount: template.exercises.length,
          updatedAt: template.updatedAt,
          exerciseNames: [
            for (final exercise in template.exercises) exercise.exerciseName,
          ],
        ),
    ]);
  }

  @override
  Future<Result<RoutineTemplate>> fetchTemplate(String id) async {
    for (final template in templates) {
      if (template.id == id) {
        return Ok(template);
      }
    }
    return const Failure(ValidationError('No se encontró la plantilla.'));
  }

  @override
  Future<Result<String>> saveTemplate({
    String? templateId,
    required String title,
    required List<RoutineExercise> exercises,
  }) async {
    final id = templateId ?? 'template-${_nextId++}';
    final template = RoutineTemplate(
      id: id,
      title: title.trim(),
      exercises: exercises,
      updatedAt: DateTime.now(),
    );

    final index = templates.indexWhere((item) => item.id == id);
    if (index == -1) {
      templates = [...templates, template];
    } else {
      final next = [...templates]..[index] = template;
      templates = next;
    }

    return Ok(id);
  }

  @override
  Future<Result<bool>> deleteTemplate(String id) async {
    templates = templates.where((template) => template.id != id).toList();
    return const Ok(true);
  }
}
