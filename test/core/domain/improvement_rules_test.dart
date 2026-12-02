import 'package:cr_pro/core/domain/improvement_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ImprovementRules.isImprovement', () {
    test('subir peso es mejora aunque bajen las reps', () {
      expect(
        ImprovementRules.isImprovement(
          previousWeightKg: 40,
          previousReps: 8,
          weightKg: 45,
          reps: 8,
        ),
        isTrue,
      );
      expect(
        ImprovementRules.isImprovement(
          previousWeightKg: 40,
          previousReps: 8,
          weightKg: 45,
          reps: 6,
        ),
        isTrue,
      );
    });

    test('mismo peso con más reps es mejora', () {
      expect(
        ImprovementRules.isImprovement(
          previousWeightKg: 40,
          previousReps: 8,
          weightKg: 40,
          reps: 10,
        ),
        isTrue,
      );
    });

    test('bajar peso y subir reps no es mejora', () {
      expect(
        ImprovementRules.isImprovement(
          previousWeightKg: 45,
          previousReps: 8,
          weightKg: 40,
          reps: 12,
        ),
        isFalse,
      );
    });

    test('mismo peso y mismas reps no es mejora', () {
      expect(
        ImprovementRules.isImprovement(
          previousWeightKg: 40,
          previousReps: 8,
          weightKg: 40,
          reps: 8,
        ),
        isFalse,
      );
    });

    test('mismo peso con menos reps no es mejora', () {
      expect(
        ImprovementRules.isImprovement(
          previousWeightKg: 40,
          previousReps: 8,
          weightKg: 40,
          reps: 6,
        ),
        isFalse,
      );
    });

    test('bajar peso manteniendo reps no es mejora', () {
      expect(
        ImprovementRules.isImprovement(
          previousWeightKg: 40,
          previousReps: 8,
          weightKg: 35,
          reps: 8,
        ),
        isFalse,
      );
    });
  });
}
