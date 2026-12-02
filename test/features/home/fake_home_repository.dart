import 'package:cr_pro/core/result/result.dart';
import 'package:cr_pro/features/home/domain/home_insights.dart';
import 'package:cr_pro/features/home/domain/home_repository.dart';

/// Builds a small, self-consistent [HomeInsights] anchored to the current week.
///
/// Widget tests use it so the home can render real content without touching
/// Supabase, Hive or the network.
HomeInsights buildTestHomeInsights({
  DateTime? now,
  int weeklyGoal = 4,
  bool withSessions = true,
  bool withNextRoutine = true,
  String nextRoutineTitle = 'Tirón',
  bool isStale = false,
}) {
  final reference = now ?? DateTime.now();
  final weekStart = DateTime(
    reference.year,
    reference.month,
    reference.day - (reference.weekday - DateTime.monday),
  );
  final weekEnd = DateTime(
    weekStart.year,
    weekStart.month,
    weekStart.day + 6,
    23,
    59,
    59,
    999,
  );

  return HomeInsights(
    weekStart: weekStart,
    weekEnd: weekEnd,
    weeklyGoal: weeklyGoal,
    sessionsCount: withSessions ? 2 : 0,
    trainedDays: withSessions
        ? [
            DateTime(weekStart.year, weekStart.month, weekStart.day + 1),
            DateTime(weekStart.year, weekStart.month, weekStart.day + 3),
          ]
        : const [],
    nextRoutine: withNextRoutine
        ? NextRoutine(
            id: 'routine-1',
            title: nextRoutineTitle,
            exerciseCount: 3,
            lastTrainedAt: DateTime(
              reference.year,
              reference.month,
              reference.day - 7,
            ),
            avgDurationSeconds: 3000,
          )
        : null,
    recentSessions: withSessions
        ? [
            RecentSession(
              id: 'session-1',
              title: 'Empuje',
              routineId: 'routine-1',
              startTime: reference,
              durationSeconds: 3200,
              setCount: 9,
              exerciseCount: 3,
              improvementsCount: 0,
              topImprovements: const [],
            ),
            RecentSession(
              id: 'session-2',
              title: 'Pierna',
              routineId: 'routine-1',
              startTime: DateTime(
                reference.year,
                reference.month,
                reference.day - 2,
                18,
              ),
              durationSeconds: 2700,
              setCount: 8,
              exerciseCount: 3,
              improvementsCount: 0,
              topImprovements: const [],
            ),
          ]
        : const [],
    improvements: const [],
    prCount: 0,
    weeklySeries: [
      for (var index = 5; index >= 0; index--)
        WeekPoint(
          weekStart: DateTime(
            weekStart.year,
            weekStart.month,
            weekStart.day - index * 7,
          ),
          improvementsCount: index == 0 ? 0 : index,
          isCurrent: index == 0,
        ),
    ],
    loadedAt: reference,
    isStale: isStale,
  );
}

/// Home repository used by integration widget tests. It always succeeds with
/// the provided insights (sample data by default).
class FakeHomeRepository implements HomeRepository {
  FakeHomeRepository({HomeInsights? insights})
    : insights = insights ?? buildTestHomeInsights();

  HomeInsights insights;
  int fetchCount = 0;

  @override
  Future<Result<HomeInsights>> fetchInsights({
    required String userId,
    required int weeklyGoal,
    required DateTime now,
    bool forceRefresh = false,
  }) async {
    fetchCount++;
    return Ok(insights);
  }
}
