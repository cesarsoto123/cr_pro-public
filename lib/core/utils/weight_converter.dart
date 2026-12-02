import 'dart:math' as math;

abstract final class WeightConverter {
  static const double lbPerKg = 2.20462;

  static double kgToLb(double kg) => _round(kg * lbPerKg, 1);

  static double lbToKg(double lb) => _round(lb / lbPerKg, 2);

  static double roundKg(double kg) => _round(kg, 2);

  static double roundLb(double lb) => _round(lb, 1);

  static String format(double value) {
    final text = value.toStringAsFixed(2);
    return text.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  static double _round(double value, int decimals) {
    final factor = math.pow(10, decimals);
    return (value * factor + 0.5).floor() / factor;
  }
}
