import '../../../core/domain/improvement_rules.dart';
import '../../history/domain/history_models.dart';
import '../../routines/domain/routine_template_summary.dart';
import 'home_insights.dart';

abstract final class HomeInsightsCalculator {
  static HomeInsights calculate({
    required List<WorkoutSessionDetail> sessions,
    required List<RoutineTemplateSummary> templates,
    required int weeklyGoal,
    required DateTime now,
  }) {
    final localNow = now.toLocal();
    final weekStart = _startOfWeek(localNow);
    final nextWeekStart = DateTime(
      weekStart.year,
      weekStart.month,
      weekStart.day + 7,
    );
    final weekEnd = nextWeekStart.subtract(const Duration(microseconds: 1));

    final ordered =
        sessions
            .where((session) => session.logs.isNotEmpty)
            .map(
              (session) => _SessionEntry(
                detail: session,
                startTime: session.summary.startTime.toLocal(),
              ),
            )
            .toList()
          ..sort((a, b) => b.startTime.compareTo(a.startTime));

    final weekSessions = ordered
        .where(
          (session) =>
              !session.startTime.isBefore(weekStart) &&
              session.startTime.isBefore(nextWeekStart),
        )
        .toList(growable: false);

    final history = _History(ordered);
    final improvements = history.improvementsForWeek(weekStart, nextWeekStart);

    return HomeInsights(
      weekStart: weekStart,
      weekEnd: weekEnd,
      weeklyGoal: weeklyGoal,
      sessionsCount: weekSessions.length,
      trainedDays: _trainedDays(weekSessions),
      nextRoutine: _nextRoutine(templates, ordered),
      recentSessions: [
        for (var index = 0; index < ordered.length && index < 3; index++)
          _recentSession(ordered[index], history.improvementsAt(index)),
      ],
      improvements: improvements,
      prCount: improvements.where((improvement) => improvement.isPr).length,
      weeklySeries: history.weeklySeries(weekStart),
      loadedAt: localNow,
    );
  }

  static DateTime _startOfWeek(DateTime local) {
    return DateTime(
      local.year,
      local.month,
      local.day - (local.weekday - DateTime.monday),
    );
  }

  static List<DateTime> _trainedDays(List<_SessionEntry> weekSessions) {
    final days = <String, DateTime>{};
    for (final session in weekSessions) {
      final day = DateTime(
        session.startTime.year,
        session.startTime.month,
        session.startTime.day,
      );
      days['${day.year}-${day.month}-${day.day}'] = day;
    }

    final sorted = days.values.toList()..sort();
    return List.unmodifiable(sorted);
  }

  static RecentSession _recentSession(
    _SessionEntry entry,
    List<HomeImprovement> improvements,
  ) {
    final summary = entry.detail.summary;
    final exerciseIds = <String>{};
    for (final log in entry.detail.logs) {
      exerciseIds.add(log.exerciseId);
    }

    return RecentSession(
      id: summary.id,
      title: summary.title,
      routineId: summary.routineId,
      startTime: entry.startTime,
      durationSeconds: summary.durationSeconds,
      setCount: entry.detail.logs.length,
      exerciseCount: exerciseIds.length,
      improvementsCount: improvements.length,
      topImprovements: List.unmodifiable(improvements.take(2)),
    );
  }

  static NextRoutine? _nextRoutine(
    List<RoutineTemplateSummary> templates,
    List<_SessionEntry> orderedSessions,
  ) {
    if (templates.isEmpty) {
      return null;
    }

    final lastTrained = <String, DateTime>{};
    final durationTotals = <String, int>{};
    final sessionCounts = <String, int>{};

    for (final entry in orderedSessions) {
      final routineId = entry.detail.summary.routineId;
      if (routineId == null) {
        continue;
      }

      final previous = lastTrained[routineId];
      if (previous == null || entry.startTime.isAfter(previous)) {
        lastTrained[routineId] = entry.startTime;
      }
      durationTotals.update(
        routineId,
        (total) => total + entry.detail.summary.durationSeconds,
        ifAbsent: () => entry.detail.summary.durationSeconds,
      );
      sessionCounts.update(routineId, (count) => count + 1, ifAbsent: () => 1);
    }

    RoutineTemplateSummary? selected;
    DateTime? selectedLastTrained;
    for (final template in templates) {
      final last = lastTrained[template.id];
      if (last == null) {
        selected = template;
        selectedLastTrained = null;
        break;
      }
      if (selected == null || last.isBefore(selectedLastTrained!)) {
        selected = template;
        selectedLastTrained = last;
      }
    }

    final count = sessionCounts[selected!.id] ?? 0;
    return NextRoutine(
      id: selected.id,
      title: selected.title,
      exerciseCount: selected.exerciseCount,
      lastTrainedAt: selectedLastTrained,
      avgDurationSeconds: count == 0
          ? null
          : (durationTotals[selected.id]! / count).round(),
    );
  }
}

class _History {
  _History(this._ordered) {
    final previousByIndex = List<Map<String, _SessionEntry>>.generate(
      _ordered.length,
      (_) => const {},
    );
    final lastOlderByExercise = <String, _SessionEntry>{};

    for (var index = _ordered.length - 1; index >= 0; index--) {
      final entry = _ordered[index];
      final exerciseIds = {for (final log in entry.detail.logs) log.exerciseId};
      final previous = <String, _SessionEntry>{};
      for (final exerciseId in exerciseIds) {
        final older = lastOlderByExercise[exerciseId];
        if (older != null) {
          previous[exerciseId] = older;
        }
      }
      previousByIndex[index] = previous;
      for (final exerciseId in exerciseIds) {
        lastOlderByExercise[exerciseId] = entry;
      }
    }

    _improvementsByIndex = List<List<HomeImprovement>>.generate(
      _ordered.length,
      (index) => _sessionImprovements(index, previousByIndex[index]),
    );
  }

  final List<_SessionEntry> _ordered;
  late final List<List<HomeImprovement>> _improvementsByIndex;

  List<HomeImprovement> improvementsAt(int index) =>
      _improvementsByIndex[index];

  List<HomeImprovement> improvementsForWeek(
    DateTime weekStart,
    DateTime nextWeekStart,
  ) {
    final bestByExercise = <String, HomeImprovement>{};

    for (var index = 0; index < _ordered.length; index++) {
      final entry = _ordered[index];
      if (entry.startTime.isBefore(weekStart) ||
          !entry.startTime.isBefore(nextWeekStart)) {
        continue;
      }

      for (final improvement in _improvementsByIndex[index]) {
        final best = bestByExercise[improvement.exerciseId];
        if (best == null || _compareImprovements(improvement, best) < 0) {
          bestByExercise[improvement.exerciseId] = improvement;
        }
      }
    }

    final improvements = bestByExercise.values.toList()
      ..sort(_compareImprovements);
    return List.unmodifiable(improvements);
  }

  List<WeekPoint> weeklySeries(DateTime currentWeekStart) {
    final points = <WeekPoint>[];

    for (var offset = 5; offset >= 0; offset--) {
      final start = DateTime(
        currentWeekStart.year,
        currentWeekStart.month,
        currentWeekStart.day - (offset * 7),
      );
      final end = DateTime(start.year, start.month, start.day + 7);
      final exerciseIds = <String>{};

      for (var index = 0; index < _ordered.length; index++) {
        final entry = _ordered[index];
        if (entry.startTime.isBefore(start) || !entry.startTime.isBefore(end)) {
          continue;
        }
        for (final improvement in _improvementsByIndex[index]) {
          exerciseIds.add(improvement.exerciseId);
        }
      }

      points.add(
        WeekPoint(
          weekStart: start,
          improvementsCount: exerciseIds.length,
          isCurrent: offset == 0,
        ),
      );
    }

    return List.unmodifiable(points);
  }

  List<HomeImprovement> _sessionImprovements(
    int index,
    Map<String, _SessionEntry> previousByExercise,
  ) {
    final entry = _ordered[index];
    final logsByExercise = <String, List<WorkoutLogEntry>>{};
    for (final log in entry.detail.logs) {
      logsByExercise.putIfAbsent(log.exerciseId, () => []).add(log);
    }

    final improvements = <HomeImprovement>[];

    for (final group in logsByExercise.entries) {
      final previousEntry = previousByExercise[group.key];
      if (previousEntry == null) {
        continue;
      }

      final previousBySet = <int, WorkoutLogEntry>{};
      for (final log in previousEntry.detail.logs) {
        if (log.exerciseId == group.key) {
          previousBySet.putIfAbsent(log.setNumber, () => log);
        }
      }

      _Candidate? best;
      for (final current in group.value) {
        final previous = previousBySet[current.setNumber];
        if (previous == null) {
          continue;
        }
        if (!ImprovementRules.isImprovement(
          previousWeightKg: previous.weightKg,
          previousReps: previous.reps,
          weightKg: current.weightKg,
          reps: current.reps,
        )) {
          continue;
        }

        final candidate = _Candidate(previous: previous, current: current);
        if (best == null || _compareCandidates(candidate, best) < 0) {
          best = candidate;
        }
      }

      if (best == null) {
        continue;
      }

      improvements.add(
        HomeImprovement(
          exerciseId: group.key,
          exerciseName: best.current.exerciseName,
          setNumber: best.current.setNumber,
          previousWeightKg: best.previous.weightKg,
          previousReps: best.previous.reps,
          weightKg: best.current.weightKg,
          reps: best.current.reps,
          comparisonDate: previousEntry.startTime,
          sessionId: entry.detail.summary.id,
          isPr: _isPr(index, best.current),
        ),
      );
    }

    improvements.sort(_compareImprovements);
    return List.unmodifiable(improvements);
  }

  bool _isPr(int index, WorkoutLogEntry current) {
    var hasOlderLogs = false;
    var maxWeight = double.negativeInfinity;
    var maxRepsAtMaxWeight = 0;

    for (
      var olderIndex = index + 1;
      olderIndex < _ordered.length;
      olderIndex++
    ) {
      for (final log in _ordered[olderIndex].detail.logs) {
        if (log.exerciseId != current.exerciseId) {
          continue;
        }
        hasOlderLogs = true;
        if (log.weightKg > maxWeight) {
          maxWeight = log.weightKg;
          maxRepsAtMaxWeight = log.reps;
        } else if (log.weightKg == maxWeight && log.reps > maxRepsAtMaxWeight) {
          maxRepsAtMaxWeight = log.reps;
        }
      }
    }

    if (!hasOlderLogs) {
      return false;
    }

    return current.weightKg > maxWeight ||
        (current.weightKg == maxWeight && current.reps > maxRepsAtMaxWeight);
  }

  static int _compareImprovements(HomeImprovement a, HomeImprovement b) {
    final weight = b.deltaWeightKg.compareTo(a.deltaWeightKg);
    if (weight != 0) {
      return weight;
    }
    final reps = b.deltaReps.compareTo(a.deltaReps);
    if (reps != 0) {
      return reps;
    }
    return a.setNumber.compareTo(b.setNumber);
  }

  static int _compareCandidates(_Candidate a, _Candidate b) {
    final weight = b.deltaWeightKg.compareTo(a.deltaWeightKg);
    if (weight != 0) {
      return weight;
    }
    final reps = b.deltaReps.compareTo(a.deltaReps);
    if (reps != 0) {
      return reps;
    }
    return a.current.setNumber.compareTo(b.current.setNumber);
  }
}

class _Candidate {
  const _Candidate({required this.previous, required this.current});

  final WorkoutLogEntry previous;
  final WorkoutLogEntry current;

  double get deltaWeightKg => current.weightKg - previous.weightKg;

  int get deltaReps => current.reps - previous.reps;
}

class _SessionEntry {
  const _SessionEntry({required this.detail, required this.startTime});

  final WorkoutSessionDetail detail;
  final DateTime startTime;
}
