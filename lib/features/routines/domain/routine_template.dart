import 'routine_exercise.dart';

class RoutineTemplate {
  const RoutineTemplate({
    required this.id,
    required this.title,
    required this.exercises,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final List<RoutineExercise> exercises;
  final DateTime updatedAt;
}
