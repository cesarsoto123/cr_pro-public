import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/domain/user_profile.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/history/data/history_providers.dart';
import 'package:cr_pro/features/history/domain/history_models.dart';
import 'package:cr_pro/features/history/domain/progress_models.dart';
import 'package:cr_pro/features/history/presentation/history_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth_repository.dart';
import 'fake_history_repository.dart';

const UserProfile _client = UserProfile(
  id: 'user-1',
  email: 'cesar@example.com',
  displayName: 'César',
  role: UserRole.client,
  preferredUnit: WeightUnit.kg,
  isActive: true,
  weeklyGoal: 4,
);

const UserProfile _coach = UserProfile(
  id: 'coach-1',
  email: 'coach@example.com',
  displayName: 'Coach',
  role: UserRole.coach,
  preferredUnit: WeightUnit.kg,
  isActive: true,
  weeklyGoal: 4,
);

void main() {
  testWidgets('muestra series, anterior y deltas', (tester) async {
    await _pump(tester, profile: _client);

    expect(find.text('Empuje'), findsOneWidget);
    expect(find.byKey(const Key('history_detail_e1_1')), findsOneWidget);
    expect(find.text('Anterior: 55 kg × 10'), findsOneWidget);
    expect(find.text('+5 kg'), findsWidgets);
    expect(find.byKey(const Key('history_progress_e1')), findsOneWidget);
  });

  testWidgets('el coach no ve el salto al progreso personal', (tester) async {
    await _pump(tester, profile: _coach);

    expect(find.text('Empuje'), findsOneWidget);
    expect(find.byKey(const Key('history_progress_e1')), findsNothing);
  });
}

Future<void> _pump(WidgetTester tester, {required UserProfile profile}) async {
  final auth = FakeAuthRepository(profile: profile, initialUserId: profile.id);
  addTearDown(auth.dispose);

  final detail = WorkoutSessionDetail(
    summary: WorkoutSessionSummary(
      id: 's1',
      title: 'Empuje',
      startTime: DateTime(2026, 11, 25, 18),
      durationSeconds: 3600,
      tonnageKg: 1160,
      setCount: 2,
    ),
    logs: [
      WorkoutLogEntry(
        exerciseId: 'e1',
        exerciseName: 'Press banca',
        setNumber: 1,
        weightKg: 60,
        reps: 10,
        rir: 2,
        completedAt: DateTime(2026, 11, 25, 18, 10),
      ),
      WorkoutLogEntry(
        exerciseId: 'e1',
        exerciseName: 'Press banca',
        setNumber: 2,
        weightKg: 70,
        reps: 8,
        rir: 1,
        completedAt: DateTime(2026, 11, 25, 18, 20),
      ),
    ],
  );
  final comparison = SessionComparison(
    detail: detail,
    previousBySet: {
      SessionComparison.keyFor('e1', 1): const ComparisonValues(
        previousWeightKg: 55,
        previousReps: 10,
        previousRir: 2,
      ),
      SessionComparison.keyFor('e1', 2): const ComparisonValues(
        previousWeightKg: 65,
        previousReps: 8,
      ),
    },
  );

  final history = FakeHistoryRepository(
    sessions: [detail.summary],
    details: {'s1': detail},
    comparisons: {'s1': comparison},
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        historyRepositoryProvider.overrideWithValue(history),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: const HistoryDetailPage(sessionId: 's1'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
