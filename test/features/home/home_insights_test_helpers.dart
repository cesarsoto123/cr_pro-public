import 'dart:async';

import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/features/home/data/home_insights_cache.dart';
import 'package:cr_pro/features/home/domain/home_insights.dart';
import 'package:cr_pro/features/home/domain/home_repository.dart';

DateTime _startOfWeek(DateTime date) {
  return DateTime(
    date.year,
    date.month,
    date.day - (date.weekday - DateTime.monday),
  );
}

HomeInsights buildHomeInsights({
  required String title,
  required DateTime loadedAt,
  int weeklyGoal = 5,
  bool isStale = false,
  DateTime? weekStart,
}) {
  final week = weekStart ?? _startOfWeek(loadedAt);
  return HomeInsights(
    weekStart: week,
    weekEnd: DateTime(
      week.year,
      week.month,
      week.day + 6,
      23,
      59,
      59,
      999,
      999,
    ),
    weeklyGoal: weeklyGoal,
    sessionsCount: 1,
    trainedDays: [DateTime(2026, 11, 24)],
    nextRoutine: NextRoutine(
      id: 'routine-1',
      title: 'Empuje',
      exerciseCount: 3,
      lastTrainedAt: DateTime(2026, 11, 20),
      avgDurationSeconds: 3000,
    ),
    recentSessions: [
      RecentSession(
        id: 'session-$title',
        title: title,
        routineId: 'routine-1',
        startTime: DateTime(2026, 11, 24, 18),
        durationSeconds: 3200,
        setCount: 9,
        exerciseCount: 3,
        improvementsCount: 1,
        topImprovements: const [],
      ),
    ],
    improvements: const [],
    prCount: 0,
    weeklySeries: [
      WeekPoint(
        weekStart: DateTime(2026, 11, 23),
        improvementsCount: 1,
        isCurrent: true,
      ),
    ],
    loadedAt: loadedAt,
    isStale: isStale,
  );
}

class FakeHomeRepository implements HomeRepository {
  FakeHomeRepository(this.result);

  Result<HomeInsights> result;
  bool controlled = false;
  final List<Completer<Result<HomeInsights>>> pending = [];
  int fetchCount = 0;
  bool? lastForceRefresh;
  String? lastUserId;
  int? lastWeeklyGoal;
  DateTime? lastNow;

  @override
  Future<Result<HomeInsights>> fetchInsights({
    required String userId,
    required int weeklyGoal,
    required DateTime now,
    bool forceRefresh = false,
  }) {
    fetchCount++;
    lastUserId = userId;
    lastWeeklyGoal = weeklyGoal;
    lastNow = now;
    lastForceRefresh = forceRefresh;

    if (controlled) {
      final completer = Completer<Result<HomeInsights>>();
      pending.add(completer);
      return completer.future;
    }

    return Future.value(result);
  }
}

class FakeHomeInsightsCache implements HomeInsightsCache {
  FakeHomeInsightsCache([Map<String, HomeInsights>? entries])
    : entries = {...?entries};

  final Map<String, HomeInsights> entries;
  bool throwOnRead = false;
  bool throwOnWrite = false;
  int readCount = 0;

  @override
  Future<HomeInsights?> read(String userId) async {
    readCount++;
    if (throwOnRead) {
      throw StateError('La caché no está disponible.');
    }
    return entries[userId];
  }

  @override
  Future<void> write(String userId, HomeInsights insights) async {
    if (throwOnWrite) {
      throw StateError('La caché no está disponible para escribir.');
    }
    entries[userId] = insights;
  }

  @override
  Future<void> clear(String userId) async {
    entries.remove(userId);
  }
}
