/// Spanish date labels used by the redesigned surfaces.
///
/// Every helper is pure: it only formats the values it receives and never
/// depends on the device locale, so labels stay stable across platforms.
abstract final class DateLabels {
  static const List<String> _weekdayLetters = [
    'L',
    'M',
    'X',
    'J',
    'V',
    'S',
    'D',
  ];

  static const List<String> _shortWeekdays = [
    'Lun',
    'Mar',
    'Mié',
    'Jue',
    'Vie',
    'Sáb',
    'Dom',
  ];

  static const List<String> _shortMonths = [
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
  ];

  /// Week strip letter for [date], from Monday (`L`) to Sunday (`D`).
  static String weekdayLetter(DateTime date) {
    return _weekdayLetters[date.weekday - DateTime.monday];
  }

  /// Abbreviated weekday, for example `Mié`.
  static String shortWeekday(DateTime date) {
    return _shortWeekdays[date.weekday - DateTime.monday];
  }

  /// Abbreviated month in lowercase, for example `nov`.
  static String shortMonth(DateTime date) {
    return _shortMonths[date.month - 1];
  }

  /// ISO-8601 week number, prefixed with the Spanish word: `Semana 48`.
  static String weekNumber(DateTime date) {
    return 'Semana ${isoWeekNumber(date)}';
  }

  /// ISO-8601 week number (weeks start on Monday, week 1 holds the first
  /// Thursday of the year).
  static int isoWeekNumber(DateTime date) {
    final week = _rawIsoWeek(date);
    if (week < 1) {
      return _isoWeeksInYear(date.year - 1);
    }
    if (week > _isoWeeksInYear(date.year)) {
      return 1;
    }
    return week;
  }

  /// Compact label for a Monday-to-Sunday week.
  ///
  /// `23–29 nov` inside one month, `30 nov – 6 dic` across months and
  /// `28 dic 2026 – 3 ene 2027` across years.
  static String weekRange(DateTime weekStart, DateTime weekEnd) {
    final startMonth = shortMonth(weekStart);
    final endMonth = shortMonth(weekEnd);

    if (weekStart.year != weekEnd.year) {
      return '${weekStart.day} $startMonth ${weekStart.year} – '
          '${weekEnd.day} $endMonth ${weekEnd.year}';
    }

    if (weekStart.month == weekEnd.month) {
      return '${weekStart.day}–${weekEnd.day} $endMonth';
    }

    return '${weekStart.day} $startMonth – ${weekEnd.day} $endMonth';
  }

  /// `Hoy`, `Ayer` or a short date such as `Mié 25 nov`.
  ///
  /// The year is appended only when [date] is not in the same year as [now].
  static String relativeDate(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final today = DateTime.utc(reference.year, reference.month, reference.day);
    final day = DateTime.utc(date.year, date.month, date.day);
    final difference = today.difference(day).inDays;

    if (difference == 0) {
      return 'Hoy';
    }
    if (difference == 1) {
      return 'Ayer';
    }

    final label = '${shortWeekday(date)} ${date.day} ${shortMonth(date)}';
    return date.year == reference.year ? label : '$label ${date.year}';
  }

  /// Human duration: `53 min`, `1 h 05 min` or `2 h`.
  static String duration(int seconds) {
    if (seconds < 60) {
      return seconds <= 0 ? '0 min' : 'menos de 1 min';
    }

    final totalMinutes = seconds ~/ 60;
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;

    if (hours == 0) {
      return '$totalMinutes min';
    }
    if (minutes == 0) {
      return '$hours h';
    }
    return '$hours h ${minutes.toString().padLeft(2, '0')} min';
  }

  static int _rawIsoWeek(DateTime date) {
    final dayOfYear =
        DateTime.utc(
          date.year,
          date.month,
          date.day,
        ).difference(DateTime.utc(date.year)).inDays +
        1;
    return ((dayOfYear - date.weekday + 10) ~/ 7);
  }

  static int _isoWeeksInYear(int year) {
    // December 28 is always in the last ISO week of its year.
    return _rawIsoWeek(DateTime.utc(year, 12, 28));
  }
}
