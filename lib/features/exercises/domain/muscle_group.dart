enum MuscleGroup {
  pecho('Pecho'),
  hombros('Hombros'),
  espalda('Espalda'),
  biceps('Bíceps'),
  triceps('Tríceps'),
  cuadriceps('Cuádriceps'),
  isquiotibiales('Isquiotibiales'),
  gluteos('Glúteos'),
  pantorrillas('Pantorrillas'),
  core('Core'),
  otro('Otro');

  const MuscleGroup(this.label);

  final String label;

  String get dbValue => label;

  static MuscleGroup fromDb(String value) {
    return MuscleGroup.values.firstWhere(
      (group) => group.label == value,
      orElse: () => MuscleGroup.otro,
    );
  }
}
