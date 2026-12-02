import 'package:cr_pro/features/exercises/data/exercise_mapper.dart';
import 'package:cr_pro/features/exercises/domain/exercise.dart';
import 'package:cr_pro/features/exercises/domain/muscle_group.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('MuscleGroup.fromDb mapea grupos conocidos y desconocidos', () {
    expect(MuscleGroup.fromDb('Pecho'), MuscleGroup.pecho);
    expect(MuscleGroup.fromDb('No existe'), MuscleGroup.otro);
  });

  test('ExerciseMapper conserva los datos en ida y vuelta', () {
    const exercise = Exercise(
      id: 'e1',
      name: 'Press de banca',
      muscleGroup: MuscleGroup.pecho,
      isCustom: true,
      isActive: true,
    );

    final map = ExerciseMapper.toMap(exercise);
    final result = ExerciseMapper.fromMap(map);

    expect(result.id, exercise.id);
    expect(result.name, exercise.name);
    expect(result.muscleGroup, exercise.muscleGroup);
    expect(result.isCustom, isTrue);
    expect(result.isActive, isTrue);
  });

  test('Exercise.copyWith actualiza nombre, grupo y estado', () {
    const exercise = Exercise(
      id: 'e1',
      name: 'Press de banca',
      muscleGroup: MuscleGroup.pecho,
      isCustom: false,
      isActive: true,
    );

    final updated = exercise.copyWith(
      name: 'Press inclinado',
      muscleGroup: MuscleGroup.hombros,
      isActive: false,
    );

    expect(updated.id, 'e1');
    expect(updated.name, 'Press inclinado');
    expect(updated.muscleGroup, MuscleGroup.hombros);
    expect(updated.isActive, isFalse);
  });
}
