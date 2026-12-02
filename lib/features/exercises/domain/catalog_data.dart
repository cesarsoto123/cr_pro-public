import 'exercise.dart';

class CatalogData {
  const CatalogData({required this.exercises, required this.fromCache});

  final List<Exercise> exercises;
  final bool fromCache;
}
