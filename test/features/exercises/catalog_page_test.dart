import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/domain/user_profile.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/exercises/data/exercise_providers.dart';
import 'package:cr_pro/features/exercises/presentation/catalog_page.dart';
import 'package:cr_pro/features/workout/data/workout_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth_repository.dart';
import '../workout/fake_active_session_repository.dart';
import 'fake_exercise_repository.dart';

const UserProfile _profile = UserProfile(
  id: 'user-1',
  email: 'cesar@example.com',
  displayName: 'César',
  role: UserRole.client,
  preferredUnit: WeightUnit.lb,
  isActive: true,
  weeklyGoal: 4,
);

Future<FakeExerciseRepository> _pumpCatalog(WidgetTester tester) async {
  tester.view.physicalSize = const Size(440 * 3, 1400 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final repository = FakeExerciseRepository();
  final auth = FakeAuthRepository(
    profile: _profile,
    initialUserId: _profile.id,
  );
  addTearDown(auth.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        exerciseRepositoryProvider.overrideWithValue(repository),
        authRepositoryProvider.overrideWithValue(auth),
        activeSessionRepositoryProvider.overrideWithValue(
          FakeActiveSessionRepository(),
        ),
      ],
      child: MaterialApp(theme: AppTheme.dark, home: const CatalogPage()),
    ),
  );
  await tester.pumpAndSettle();

  return repository;
}

void main() {
  testWidgets('muestra los ejercicios base y personalizados', (tester) async {
    await _pumpCatalog(tester);

    expect(find.text('Press de banca'), findsOneWidget);
    expect(find.text('Sentadilla libre'), findsOneWidget);
    expect(find.textContaining('Personalizado'), findsOneWidget);
  });

  testWidgets('busca ejercicios por nombre', (tester) async {
    await _pumpCatalog(tester);

    await tester.enterText(find.byKey(const Key('catalog_search')), 'press');
    await tester.pump();

    expect(find.text('Press de banca'), findsOneWidget);
    expect(find.text('Sentadilla libre'), findsNothing);
  });

  testWidgets('filtra por grupo muscular', (tester) async {
    await _pumpCatalog(tester);

    await tester.tap(find.byKey(const Key('muscle_chip_pecho')));
    await tester.pump();

    expect(find.text('Press de banca'), findsOneWidget);
    expect(find.text('Sentadilla libre'), findsNothing);
  });

  testWidgets('crea un ejercicio personalizado', (tester) async {
    await _pumpCatalog(tester);

    await tester.tap(find.byKey(const Key('catalog_add')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('exercise_name')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('exercise_name')),
      'Sentadilla búlgara',
    );
    await tester.tap(find.byKey(const Key('exercise_save')));
    await tester.pumpAndSettle();

    expect(find.text('Sentadilla búlgara'), findsOneWidget);
  });
}
