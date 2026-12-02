import 'package:cr_pro/core/utils/date_labels.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('weekdayLetter', () {
    test('usa L M X J V S D de lunes a domingo', () {
      final monday = DateTime(2026, 11, 23);
      expect(
        [
          for (var i = 0; i < 7; i++)
            DateLabels.weekdayLetter(_addDays(monday, i)),
        ],
        ['L', 'M', 'X', 'J', 'V', 'S', 'D'],
      );
    });
  });

  group('shortWeekday', () {
    test('abrevia los días en español, con acento en miércoles', () {
      final monday = DateTime(2026, 11, 23);
      expect(
        [
          for (var i = 0; i < 7; i++)
            DateLabels.shortWeekday(_addDays(monday, i)),
        ],
        ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'],
      );
    });
  });

  group('shortMonth', () {
    test('abrevia los doce meses', () {
      expect(
        [
          for (var month = 1; month <= 12; month++)
            DateLabels.shortMonth(DateTime(2026, month, 1)),
        ],
        [
          'ene',
          'feb',
          'mar',
          'abr',
          'may',
          'jun',
          'jul',
          'ago',
          'sep',
          'oct',
          'nov',
          'dic',
        ],
      );
    });
  });

  group('weekNumber', () {
    test('calcula la semana ISO del 23 de noviembre de 2026', () {
      expect(DateLabels.weekNumber(DateTime(2026, 11, 23)), 'Semana 48');
    });

    test('el 1 de enero de 2026 pertenece a la semana 1', () {
      expect(DateLabels.weekNumber(DateTime(2026, 1, 1)), 'Semana 1');
    });

    test('el 1 de enero de 2021 pertenece a la última semana de 2020', () {
      expect(DateLabels.weekNumber(DateTime(2021, 1, 1)), 'Semana 53');
    });

    test('el lunes 4 de enero de 2021 abre la semana 1', () {
      expect(DateLabels.weekNumber(DateTime(2021, 1, 4)), 'Semana 1');
    });
  });

  group('weekRange', () {
    test('muestra el rango dentro del mismo mes', () {
      expect(
        DateLabels.weekRange(DateTime(2026, 11, 23), DateTime(2026, 11, 29)),
        '23–29 nov',
      );
    });

    test('incluye ambos meses cuando el rango cruza de mes', () {
      expect(
        DateLabels.weekRange(DateTime(2026, 11, 30), DateTime(2026, 12, 6)),
        '30 nov – 6 dic',
      );
    });

    test('incluye ambos años cuando el rango cruza de año', () {
      expect(
        DateLabels.weekRange(DateTime(2026, 12, 28), DateTime(2027, 1, 3)),
        '28 dic 2026 – 3 ene 2027',
      );
    });
  });

  group('relativeDate', () {
    final now = DateTime(2026, 11, 29, 10, 30);

    test('hoy y ayer usan palabras', () {
      expect(
        DateLabels.relativeDate(DateTime(2026, 11, 29, 7), now: now),
        'Hoy',
      );
      expect(
        DateLabels.relativeDate(DateTime(2026, 11, 28, 21), now: now),
        'Ayer',
      );
    });

    test('el resto usa día abreviado y fecha corta', () {
      expect(
        DateLabels.relativeDate(DateTime(2026, 11, 25, 18), now: now),
        'Mié 25 nov',
      );
    });

    test('incluye el año cuando es distinto al actual', () {
      expect(
        DateLabels.relativeDate(DateTime(2025, 12, 25), now: now),
        'Jue 25 dic 2025',
      );
    });
  });

  group('duration', () {
    test('formatea minutos y horas', () {
      expect(DateLabels.duration(30), 'menos de 1 min');
      expect(DateLabels.duration(60), '1 min');
      expect(DateLabels.duration(3200), '53 min');
      expect(DateLabels.duration(3900), '1 h 05 min');
      expect(DateLabels.duration(7200), '2 h');
    });
  });
}

DateTime _addDays(DateTime date, int days) {
  return DateTime(date.year, date.month, date.day + days);
}
