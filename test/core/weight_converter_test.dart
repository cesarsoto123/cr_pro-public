import 'package:cr_pro/core/utils/weight_converter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WeightConverter', () {
    test('convierte lb a kg con 2 decimales', () {
      expect(WeightConverter.lbToKg(100), closeTo(45.36, 0.001));
    });

    test('convierte kg a lb con 1 decimal', () {
      expect(WeightConverter.kgToLb(60), closeTo(132.3, 0.001));
    });

    test('redondea kg a 2 decimales', () {
      expect(WeightConverter.roundKg(61.236), 61.24);
    });

    test('redondea lb a 1 decimal', () {
      expect(WeightConverter.roundLb(132.25), 132.3);
    });
  });
}
