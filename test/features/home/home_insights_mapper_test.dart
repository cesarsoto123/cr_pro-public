import 'package:cr_pro/features/home/data/home_insights_mapper.dart';
import 'package:cr_pro/features/home/domain/home_insights.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HomeInsightsMapper', () {
    test('HomeInsights sobrevive el round-trip a JSON', () {
      final weightImprovement = HomeImprovement(
        exerciseId: 'e1',
        exerciseName: 'Press de banca',
        setNumber: 1,
        previousWeightKg: 40,
        previousReps: 8,
        weightKg: 45,
        reps: 8,
        comparisonDate: DateTime(2026, 11, 20, 18, 5, 30),
        sessionId: 's1',
        isPr: true,
      );
      final repsImprovement = HomeImprovement(
        exerciseId: 'e2',
        exerciseName: 'Sentadilla',
        setNumber: 2,
        previousWeightKg: 60,
        previousReps: 8,
        weightKg: 60,
        reps: 10,
        comparisonDate: DateTime(2026, 11, 21, 7, 45),
        sessionId: 's1',
      );
      final mutedImprovement = HomeImprovement(
        exerciseId: 'e3',
        exerciseName: 'Remo',
        setNumber: 3,
        previousWeightKg: 50,
        previousReps: 10,
        weightKg: 45,
        reps: 10,
        comparisonDate: DateTime(2026, 11, 22, 19),
        sessionId: 's1',
      );

      final insights = HomeInsights(
        weekStart: DateTime(2026, 11, 23),
        weekEnd: DateTime(2026, 11, 29, 23, 59, 59, 999, 999),
        weeklyGoal: 5,
        sessionsCount: 3,
        trainedDays: [DateTime(2026, 11, 24), DateTime(2026, 11, 26)],
        nextRoutine: NextRoutine(
          id: 'r1',
          title: 'Empuje',
          exerciseCount: 6,
          lastTrainedAt: DateTime(2026, 11, 20, 18, 30, 15),
          avgDurationSeconds: 3600,
        ),
        recentSessions: [
          RecentSession(
            id: 's1',
            title: 'Empuje',
            routineId: 'r1',
            startTime: DateTime(2026, 11, 26, 18, 30),
            durationSeconds: 3500,
            setCount: 12,
            exerciseCount: 4,
            improvementsCount: 2,
            topImprovements: [weightImprovement, repsImprovement],
          ),
        ],
        improvements: [weightImprovement, repsImprovement, mutedImprovement],
        prCount: 1,
        weeklySeries: [
          WeekPoint(
            weekStart: DateTime(2026, 11, 16),
            improvementsCount: 2,
            isCurrent: false,
          ),
          WeekPoint(
            weekStart: DateTime(2026, 11, 23),
            improvementsCount: 2,
            isCurrent: true,
          ),
        ],
        loadedAt: DateTime(2026, 11, 28, 9, 15, 30, 123, 456),
        isStale: true,
      );

      final map = HomeInsightsMapper.toMap(insights);

      expect(map['loadedAt'], '2026-11-28T09:15:30.123456');
      expect(
        (map['improvements'] as List<dynamic>).first,
        containsPair('kind', 'weight'),
      );
      expect(map['isStale'], isTrue);

      final restored = HomeInsightsMapper.fromMap(map);

      expect(restored.weekStart, insights.weekStart);
      expect(restored.weekEnd, insights.weekEnd);
      expect(restored.weeklyGoal, 5);
      expect(restored.sessionsCount, 3);
      expect(restored.trainedDays, insights.trainedDays);
      expect(restored.loadedAt, insights.loadedAt);
      expect(restored.loadedAt.millisecond, 123);
      expect(restored.loadedAt.microsecond, 456);
      expect(restored.isStale, isTrue);
      expect(restored.prCount, 1);

      final routine = restored.nextRoutine!;
      expect(routine.id, 'r1');
      expect(routine.title, 'Empuje');
      expect(routine.exerciseCount, 6);
      expect(routine.lastTrainedAt, DateTime(2026, 11, 20, 18, 30, 15));
      expect(routine.avgDurationSeconds, 3600);

      final session = restored.recentSessions.single;
      expect(session.id, 's1');
      expect(session.title, 'Empuje');
      expect(session.routineId, 'r1');
      expect(session.startTime, DateTime(2026, 11, 26, 18, 30));
      expect(session.durationSeconds, 3500);
      expect(session.setCount, 12);
      expect(session.exerciseCount, 4);
      expect(session.improvementsCount, 2);
      expect(session.topImprovements, hasLength(2));

      final weight = restored.improvements[0];
      expect(weight.exerciseId, 'e1');
      expect(weight.exerciseName, 'Press de banca');
      expect(weight.setNumber, 1);
      expect(weight.previousWeightKg, 40);
      expect(weight.previousReps, 8);
      expect(weight.weightKg, 45);
      expect(weight.reps, 8);
      expect(weight.comparisonDate, DateTime(2026, 11, 20, 18, 5, 30));
      expect(weight.sessionId, 's1');
      expect(weight.isPr, isTrue);
      expect(weight.kind, HomeImprovementKind.weight);

      final reps = restored.improvements[1];
      expect(reps.isPr, isFalse);
      expect(reps.kind, HomeImprovementKind.reps);
      expect(restored.improvements[2].kind, HomeImprovementKind.muted);

      final lastPoint = restored.weeklySeries.last;
      expect(lastPoint.weekStart, DateTime(2026, 11, 23));
      expect(lastPoint.improvementsCount, 2);
      expect(lastPoint.isCurrent, isTrue);
      expect(restored.weeklySeries.first.isCurrent, isFalse);
    });

    test('nextRoutine y sus campos opcionales nulos sobreviven', () {
      final insights = HomeInsights(
        weekStart: DateTime(2026, 11, 23),
        weekEnd: DateTime(2026, 11, 29, 23, 59, 59, 999, 999),
        weeklyGoal: 4,
        sessionsCount: 0,
        trainedDays: const [],
        nextRoutine: const NextRoutine(
          id: 'r1',
          title: 'Pierna',
          exerciseCount: 5,
        ),
        recentSessions: const [],
        improvements: const [],
        prCount: 0,
        weeklySeries: const [],
        loadedAt: DateTime(2026, 11, 28, 10),
      );

      final restored = HomeInsightsMapper.fromMap(
        HomeInsightsMapper.toMap(insights),
      );

      expect(restored.nextRoutine, isNotNull);
      expect(restored.nextRoutine!.lastTrainedAt, isNull);
      expect(restored.nextRoutine!.avgDurationSeconds, isNull);
      expect(restored.trainedDays, isEmpty);
      expect(restored.recentSessions, isEmpty);
      expect(restored.improvements, isEmpty);
      expect(restored.weeklySeries, isEmpty);
      expect(restored.isStale, isFalse);
    });

    test('sin siguiente rutina el round-trip conserva null', () {
      final insights = HomeInsights(
        weekStart: DateTime(2026, 11, 23),
        weekEnd: DateTime(2026, 11, 29, 23, 59, 59, 999, 999),
        weeklyGoal: 4,
        sessionsCount: 0,
        trainedDays: const [],
        recentSessions: const [],
        improvements: const [],
        prCount: 0,
        weeklySeries: const [],
        loadedAt: DateTime(2026, 11, 28, 10),
      );

      final restored = HomeInsightsMapper.fromMap(
        HomeInsightsMapper.toMap(insights),
      );

      expect(restored.nextRoutine, isNull);
    });
  });
}
