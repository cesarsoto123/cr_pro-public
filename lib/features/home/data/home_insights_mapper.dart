import '../domain/home_insights.dart';

abstract final class HomeInsightsMapper {
  static Map<String, dynamic> toMap(HomeInsights insights) {
    return {
      'weekStart': insights.weekStart.toIso8601String(),
      'weekEnd': insights.weekEnd.toIso8601String(),
      'weeklyGoal': insights.weeklyGoal,
      'sessionsCount': insights.sessionsCount,
      'trainedDays': [
        for (final day in insights.trainedDays) day.toIso8601String(),
      ],
      'nextRoutine': insights.nextRoutine == null
          ? null
          : _nextRoutineToMap(insights.nextRoutine!),
      'recentSessions': [
        for (final session in insights.recentSessions)
          _recentSessionToMap(session),
      ],
      'improvements': [
        for (final improvement in insights.improvements)
          _improvementToMap(improvement),
      ],
      'prCount': insights.prCount,
      'weeklySeries': [
        for (final point in insights.weeklySeries) _weekPointToMap(point),
      ],
      'loadedAt': insights.loadedAt.toIso8601String(),
      'isStale': insights.isStale,
    };
  }

  static HomeInsights fromMap(Map<String, dynamic> map) {
    final rawNextRoutine = map['nextRoutine'];

    return HomeInsights(
      weekStart: _date(map['weekStart']),
      weekEnd: _date(map['weekEnd']),
      weeklyGoal: _int(map['weeklyGoal']),
      sessionsCount: _int(map['sessionsCount']),
      trainedDays: [for (final day in _list(map['trainedDays'])) _date(day)],
      nextRoutine: rawNextRoutine == null
          ? null
          : _nextRoutineFromMap(_map(rawNextRoutine)),
      recentSessions: [
        for (final session in _list(map['recentSessions']))
          _recentSessionFromMap(_map(session)),
      ],
      improvements: [
        for (final improvement in _list(map['improvements']))
          _improvementFromMap(_map(improvement)),
      ],
      prCount: _int(map['prCount']),
      weeklySeries: [
        for (final point in _list(map['weeklySeries']))
          _weekPointFromMap(_map(point)),
      ],
      loadedAt: _date(map['loadedAt']),
      isStale: _bool(map['isStale']),
    );
  }

  static Map<String, dynamic> _nextRoutineToMap(NextRoutine routine) {
    return {
      'id': routine.id,
      'title': routine.title,
      'exerciseCount': routine.exerciseCount,
      'lastTrainedAt': routine.lastTrainedAt?.toIso8601String(),
      'avgDurationSeconds': routine.avgDurationSeconds,
    };
  }

  static NextRoutine _nextRoutineFromMap(Map<String, dynamic> map) {
    return NextRoutine(
      id: map['id'] as String,
      title: map['title'] as String,
      exerciseCount: _int(map['exerciseCount']),
      lastTrainedAt: _dateOrNull(map['lastTrainedAt']),
      avgDurationSeconds: _intOrNull(map['avgDurationSeconds']),
    );
  }

  static Map<String, dynamic> _recentSessionToMap(RecentSession session) {
    return {
      'id': session.id,
      'title': session.title,
      'routineId': session.routineId,
      'startTime': session.startTime.toIso8601String(),
      'durationSeconds': session.durationSeconds,
      'setCount': session.setCount,
      'exerciseCount': session.exerciseCount,
      'improvementsCount': session.improvementsCount,
      'topImprovements': [
        for (final improvement in session.topImprovements)
          _improvementToMap(improvement),
      ],
    };
  }

  static RecentSession _recentSessionFromMap(Map<String, dynamic> map) {
    return RecentSession(
      id: map['id'] as String,
      title: map['title'] as String,
      routineId: map['routineId'] as String?,
      startTime: _date(map['startTime']),
      durationSeconds: _int(map['durationSeconds']),
      setCount: _int(map['setCount']),
      exerciseCount: _int(map['exerciseCount']),
      improvementsCount: _int(map['improvementsCount']),
      topImprovements: [
        for (final improvement in _list(map['topImprovements']))
          _improvementFromMap(_map(improvement)),
      ],
    );
  }

  static Map<String, dynamic> _improvementToMap(HomeImprovement improvement) {
    return {
      'exerciseId': improvement.exerciseId,
      'exerciseName': improvement.exerciseName,
      'setNumber': improvement.setNumber,
      'previousWeightKg': improvement.previousWeightKg,
      'previousReps': improvement.previousReps,
      'weightKg': improvement.weightKg,
      'reps': improvement.reps,
      'comparisonDate': improvement.comparisonDate.toIso8601String(),
      'sessionId': improvement.sessionId,
      'kind': improvement.kind.name,
      'isPr': improvement.isPr,
    };
  }

  static HomeImprovement _improvementFromMap(Map<String, dynamic> map) {
    // `kind` es derivado de los pesos/reps; se conserva en el JSON para
    // inspección y compatibilidad, pero el modelo lo recalcula.
    return HomeImprovement(
      exerciseId: map['exerciseId'] as String,
      exerciseName: map['exerciseName'] as String,
      setNumber: _int(map['setNumber']),
      previousWeightKg: _double(map['previousWeightKg']),
      previousReps: _int(map['previousReps']),
      weightKg: _double(map['weightKg']),
      reps: _int(map['reps']),
      comparisonDate: _date(map['comparisonDate']),
      sessionId: map['sessionId'] as String,
      isPr: _bool(map['isPr']),
    );
  }

  static Map<String, dynamic> _weekPointToMap(WeekPoint point) {
    return {
      'weekStart': point.weekStart.toIso8601String(),
      'improvementsCount': point.improvementsCount,
      'isCurrent': point.isCurrent,
    };
  }

  static WeekPoint _weekPointFromMap(Map<String, dynamic> map) {
    return WeekPoint(
      weekStart: _date(map['weekStart']),
      improvementsCount: _int(map['improvementsCount']),
      isCurrent: _bool(map['isCurrent']),
    );
  }

  static Map<String, dynamic> _map(Object? value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    throw FormatException('Objeto inválido en la caché de home: $value');
  }

  static List<dynamic> _list(Object? value) {
    if (value is List) {
      return value;
    }
    throw FormatException('Lista inválida en la caché de home: $value');
  }

  static DateTime _date(Object? value) {
    final parsed = _dateOrNull(value);
    if (parsed == null) {
      throw FormatException('Fecha inválida en la caché de home: $value');
    }
    return parsed;
  }

  static DateTime? _dateOrNull(Object? value) {
    if (value == null) {
      return null;
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return null;
  }

  static int _int(Object? value) {
    if (value is num) {
      return value.toInt();
    }
    throw FormatException('Entero inválido en la caché de home: $value');
  }

  static int? _intOrNull(Object? value) {
    if (value == null) {
      return null;
    }
    return _int(value);
  }

  static double _double(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    throw FormatException('Número inválido en la caché de home: $value');
  }

  static bool _bool(Object? value) {
    if (value is bool) {
      return value;
    }
    throw FormatException('Booleano inválido en la caché de home: $value');
  }
}
