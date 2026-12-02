import 'package:cr_pro/core/utils/search_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normaliza mayúsculas y acentos', () {
    expect(normalizeForSearch('Bíceps'), 'biceps');
    expect(normalizeForSearch('Sentadilla búlgara'), 'sentadilla bulgara');
    expect(normalizeForSearch('PRESS DE BANCA'), 'press de banca');
  });
}
