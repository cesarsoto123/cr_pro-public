enum HomeImprovementKind { weight, reps, muted }

class HomeInsights {
  const HomeInsights({
    required this.weekStart,
    required this.weekEnd,
    required this.weeklyGoal,
    required this.sessionsCount,
    required this.trainedDays,
    this.nextRoutine,
    required this.recentSessions,
    required this.improvements,
    required this.prCount,
    required this.weeklySeries,
    required this.loadedAt,
    this.isStale = false,
    this.fromCache = false,
  });

  final DateTime weekStart;
  final DateTime weekEnd;
  final int weeklyGoal;
  final int sessionsCount;
  final List<DateTime> trainedDays;
  final NextRoutine? nextRoutine;
  final List<RecentSession> recentSessions;
  final List<HomeImprovement> improvements;
  final int prCount;
  final List<WeekPoint> weeklySeries;
  final DateTime loadedAt;
  final bool isStale;

  /// True when the repository answered from the local cache and a background
  /// network probe still needs to confirm connectivity.
  final bool fromCache;

  HomeInsights copyWith({
    bool? isStale,
    DateTime? loadedAt,
    int? weeklyGoal,
    bool? fromCache,
  }) {
    return HomeInsights(
      weekStart: weekStart,
      weekEnd: weekEnd,
      weeklyGoal: weeklyGoal ?? this.weeklyGoal,
      sessionsCount: sessionsCount,
      trainedDays: trainedDays,
      nextRoutine: nextRoutine,
      recentSessions: recentSessions,
      improvements: improvements,
      prCount: prCount,
      weeklySeries: weeklySeries,
      loadedAt: loadedAt ?? this.loadedAt,
      isStale: isStale ?? this.isStale,
      fromCache: fromCache ?? this.fromCache,
    );
  }
}

class NextRoutine {
  const NextRoutine({
    required this.id,
    required this.title,
    required this.exerciseCount,
    this.lastTrainedAt,
    this.avgDurationSeconds,
  });

  final String id;
  final String title;
  final int exerciseCount;
  final DateTime? lastTrainedAt;
  final int? avgDurationSeconds;
}

class RecentSession {
  const RecentSession({
    required this.id,
    required this.title,
    this.routineId,
    required this.startTime,
    required this.durationSeconds,
    required this.setCount,
    required this.exerciseCount,
    required this.improvementsCount,
    required this.topImprovements,
  });

  final String id;
  final String title;
  final String? routineId;
  final DateTime startTime;
  final int durationSeconds;
  final int setCount;
  final int exerciseCount;
  final int improvementsCount;
  final List<HomeImprovement> topImprovements;
}

class HomeImprovement {
  const HomeImprovement({
    required this.exerciseId,
    required this.exerciseName,
    required this.setNumber,
    required this.previousWeightKg,
    required this.previousReps,
    required this.weightKg,
    required this.reps,
    required this.comparisonDate,
    required this.sessionId,
    this.isPr = false,
  });

  final String exerciseId;
  final String exerciseName;
  final int setNumber;
  final double previousWeightKg;
  final int previousReps;
  final double weightKg;
  final int reps;
  final DateTime comparisonDate;
  final String sessionId;
  final bool isPr;

  double get deltaWeightKg => weightKg - previousWeightKg;

  int get deltaReps => reps - previousReps;

  HomeImprovementKind get kind {
    if (deltaWeightKg > 0) {
      return HomeImprovementKind.weight;
    }
    if (deltaWeightKg == 0 && deltaReps > 0) {
      return HomeImprovementKind.reps;
    }
    return HomeImprovementKind.muted;
  }
}

class WeekPoint {
  const WeekPoint({
    required this.weekStart,
    required this.improvementsCount,
    required this.isCurrent,
  });

  final DateTime weekStart;
  final int improvementsCount;
  final bool isCurrent;
}
