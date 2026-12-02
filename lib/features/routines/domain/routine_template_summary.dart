class RoutineTemplateSummary {
  const RoutineTemplateSummary({
    required this.id,
    required this.title,
    required this.exerciseCount,
    required this.updatedAt,
    this.exerciseNames = const [],
  });

  final String id;
  final String title;
  final int exerciseCount;
  final DateTime updatedAt;
  final List<String> exerciseNames;
}
