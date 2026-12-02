abstract final class ExerciseValidators {
  static String? name(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) {
      return 'El nombre es obligatorio.';
    }
    if (name.length > 100) {
      return 'El nombre no puede superar los 100 caracteres.';
    }
    return null;
  }
}
