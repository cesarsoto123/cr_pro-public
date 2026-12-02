import 'package:cr_pro/app/app.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/domain/user_profile.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/coach/data/coach_providers.dart';
import 'package:cr_pro/features/coach/domain/coach_models.dart';
import 'package:cr_pro/features/coach/presentation/coach_home_page.dart';
import 'package:cr_pro/features/history/data/history_providers.dart';
import 'package:cr_pro/features/history/domain/history_models.dart';
import 'package:cr_pro/features/history/presentation/history_detail_page.dart';
import 'package:cr_pro/features/history/presentation/history_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/fake_auth_repository.dart';
import '../history/fake_history_repository.dart';

const UserProfile _coach = UserProfile(
  id: 'coach-1',
  email: 'coach@example.com',
  displayName: 'Coach Demo',
  role: UserRole.coach,
  preferredUnit: WeightUnit.kg,
  isActive: true,
  weeklyGoal: 4,
);

const CoachClient _client = CoachClient(
  clientId: 'c1',
  displayName: 'Cliente Uno',
  email: 'cliente@example.com',
  sessionCount: 2,
);

void main() {
  testWidgets('el coach entra en su superficie legacy clara', (tester) async {
    tester.view.physicalSize = const Size(440 * 3, 1200 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final auth = FakeAuthRepository(profile: _coach, initialUserId: _coach.id);
    addTearDown(auth.dispose);

    final detail = WorkoutSessionDetail(
      summary: WorkoutSessionSummary(
        id: 's1',
        title: 'Empuje',
        startTime: DateTime(2026, 11, 25, 18),
        durationSeconds: 3600,
        tonnageKg: 1200,
        setCount: 2,
      ),
      logs: [
        WorkoutLogEntry(
          exerciseId: 'e1',
          exerciseName: 'Press banca',
          setNumber: 1,
          weightKg: 60,
          reps: 10,
          completedAt: DateTime(2026, 11, 25, 18, 10),
        ),
        WorkoutLogEntry(
          exerciseId: 'e1',
          exerciseName: 'Press banca',
          setNumber: 2,
          weightKg: 65,
          reps: 8,
          completedAt: DateTime(2026, 11, 25, 18, 20),
        ),
      ],
    );
    final history = FakeHistoryRepository(
      sessions: [detail.summary],
      details: {'s1': detail},
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          coachClientsProvider.overrideWith((ref) async => const [_client]),
          historyRepositoryProvider.overrideWithValue(history),
        ],
        child: const CrProApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CRpro Coach'), findsOneWidget);
    expect(find.byKey(const Key('coach_client_c1')), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byType(CoachHomePage))).brightness,
      Brightness.light,
    );

    GoRouter.of(tester.element(find.byType(CoachHomePage))).go('/profile');
    await tester.pumpAndSettle();
    expect(find.byType(CoachHomePage), findsOneWidget);

    await tester.tap(find.byKey(const Key('coach_client_c1')));
    await tester.pumpAndSettle();

    expect(find.text('Historial del cliente'), findsOneWidget);
    expect(find.byKey(const Key('history_s1')), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byType(HistoryPage))).brightness,
      Brightness.light,
    );

    await tester.tap(find.byKey(const Key('history_s1')));
    await tester.pumpAndSettle();

    expect(find.byType(HistoryDetailPage), findsOneWidget);
    expect(find.text('Detalle del entrenamiento'), findsOneWidget);
    expect(find.byKey(const Key('history_detail_e1_1')), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byType(HistoryDetailPage))).brightness,
      Brightness.light,
    );
  });
}
