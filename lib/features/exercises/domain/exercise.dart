import 'muscle_group.dart';

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.muscleGroup,
    required this.isCustom,
    required this.isActive,
  });

  final String id;
  final String name;
  final MuscleGroup muscleGroup;
  final bool isCustom;
  final bool isActive;

  Exercise copyWith({
    String? name,
    MuscleGroup? muscleGroup,
    bool? isCustom,
    bool? isActive,
  }) {
    return Exercise(
      id: id,
      name: name ?? this.name,
      muscleGroup: muscleGroup ?? this.muscleGroup,
      isCustom: isCustom ?? this.isCustom,
      isActive: isActive ?? this.isActive,
    );
  }
}
