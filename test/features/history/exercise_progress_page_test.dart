import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/domain/user_profile.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/history/data/history_providers.dart';
import 'package:cr_pro/features/history/domain/history_models.dart';
import 'package:cr_pro/features/history/presentation/exercise_progress_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth_repository.dart';
import 'fake_history_repository.dart';

const UserProfile _profile = UserProfile(
  id: 'user-1',
  email: 'cesar@example.com',
  displayName: 'César',
  role: UserRole.client,
  preferredUnit: WeightUnit.lb,
  isActive: true,
  weeklyGoal: 4,
);

void main() {
  testWidgets('muestra mejor peso, mejores reps y la gráfica', (tester) async {
    await _pump(tester);

    expect(find.text('Press banca'), findsOneWidget);
    expect(find.text('Mejor peso'), findsOneWidget);
    expect(find.text('45 lb'), findsOneWidget);
    expect(find.text('Mejores reps'), findsOneWidget);
    expect(find.text('10'), findsWidgets);
    expect(find.byKey(const Key('progress_chart')), findsOneWidget);
    expect(find.byKey(const Key('progress_session_s2')), findsOneWidget);
  });

  testWidgets('cambia entre peso y reps', (tester) async {
    await _pump(tester);

    expect(find.text('Mejor peso por sesión'), findsOneWidget);
    await tester.tap(find.byKey(const Key('progress_metric_reps')));
    await tester.pumpAndSettle();
    expect(find.text('Mejores reps por sesión'), findsOneWidget);
  });

  testWidgets('la sesión muestra el delta contra la anterior', (tester) async {
    await _pump(tester);

    final row = find.byKey(const Key('progress_session_s2'));
    expect(
      find.descendant(of: row, matching: find.text('+5 lb')),
      findsOneWidget,
    );
  });

  testWidgets('sin puntos muestra el estado vacío', (tester) async {
    await _pump(tester, points: const []);

    expect(find.text('Aún no hay registros'), findsOneWidget);
    expect(find.byKey(const Key('progress_chart')), findsNothing);
  });
}

Future<void> _pump(
  WidgetTester tester, {
  List<ExerciseProgressPoint>? points,
}) async {
  final auth = FakeAuthRepository(
    profile: _profile,
    initialUserId: _profile.id,
  );
  addTearDown(auth.dispose);

  final history = FakeHistoryRepository(
    progressPoints:
        points ??
        [
          ExerciseProgressPoint(
            sessionId: 's1',
            date: DateTime(2026, 11, 22),
            maxWeightKg: 18.144,
            volumeKg: 500,
            bestWeightReps: 8,
            bestReps: 10,
            bestRepsWeightKg: 18.144,
            sessionTitle: 'Empuje A',
            durationSeconds: 3000,
          ),
          ExerciseProgressPoint(
            sessionId: 's2',
            date: DateTime(2026, 11, 29),
            maxWeightKg: 20.411,
            volumeKg: 600,
            bestWeightReps: 8,
            bestReps: 10,
            bestRepsWeightKg: 20.411,
            sessionTitle: 'Empuje B',
            durationSeconds: 3200,
          ),
        ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        historyRepositoryProvider.overrideWithValue(history),
      ],
      child: MaterialApp(
        theme: AppTheme.dark,
        home: const ExerciseProgressPage(
          exerciseId: 'e1',
          exerciseName: 'Press banca',
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
