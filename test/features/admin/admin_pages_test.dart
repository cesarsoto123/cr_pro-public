import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/features/admin/data/admin_providers.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/admin/domain/admin_models.dart';
import 'package:cr_pro/features/admin/presentation/admin_exercises_page.dart';
import 'package:cr_pro/features/admin/presentation/admin_home_page.dart';
import 'package:cr_pro/features/admin/presentation/admin_users_page.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/exercises/domain/exercise.dart';
import 'package:cr_pro/features/exercises/domain/muscle_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../auth/fake_auth_repository.dart';

const Exercise _squat = Exercise(
  id: 'e1',
  name: 'Sentadilla',
  muscleGroup: MuscleGroup.cuadriceps,
  isCustom: false,
  isActive: true,
);

const Exercise _bench = Exercise(
  id: 'e2',
  name: 'Press banca',
  muscleGroup: MuscleGroup.pecho,
  isCustom: false,
  isActive: false,
);

const AdminUser _client = AdminUser(
  id: 'u1',
  email: 'ana@example.com',
  displayName: 'Ana Cliente',
  role: UserRole.client,
  isActive: true,
);

const AdminUser _suspended = AdminUser(
  id: 'u2',
  email: 'luis@example.com',
  displayName: 'Luis Suspendido',
  role: UserRole.client,
  isActive: false,
);

void main() {
  testWidgets('muestra y filtra los ejercicios globales', (tester) async {
    await _pump(
      tester,
      const AdminExercisesPage(),
      overrides: [
        adminGlobalExercisesProvider.overrideWith(
          (ref) async => const [_squat, _bench],
        ),
      ],
    );

    expect(find.byKey(const Key('admin_exercise_e1')), findsOneWidget);
    expect(find.byKey(const Key('admin_exercise_e2')), findsOneWidget);
    expect(find.text('Cuádriceps'), findsOneWidget);
    expect(find.text('Pecho · Inactivo'), findsOneWidget);
    expect(find.byKey(const Key('admin_exercise_add')), findsOneWidget);
  });

  testWidgets('abre el formulario de ejercicio global', (tester) async {
    await _pump(
      tester,
      const AdminExercisesPage(),
      overrides: [
        adminGlobalExercisesProvider.overrideWith(
          (ref) async => const [_squat],
        ),
      ],
    );

    await tester.tap(find.byKey(const Key('admin_exercise_add')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('admin_exercise_name')), findsOneWidget);
    expect(find.byKey(const Key('admin_exercise_save')), findsOneWidget);
    expect(find.text('Nuevo ejercicio global'), findsOneWidget);
  });

  testWidgets('muestra usuarios y filtra por nombre', (tester) async {
    await _pump(
      tester,
      const AdminUsersPage(),
      overrides: [
        adminUsersProvider.overrideWith(
          (ref) async => const [_client, _suspended],
        ),
        adminLinksProvider.overrideWith((ref) async => const []),
      ],
    );

    expect(find.byKey(const Key('admin_users_search')), findsOneWidget);
    expect(find.byKey(const Key('admin_user_u1')), findsOneWidget);
    expect(
      find.text('luis@example.com · Cliente · Suspendido'),
      findsOneWidget,
    );
    expect(find.textContaining('Herramienta heredada'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('admin_users_search')), 'ana');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('admin_user_u1')), findsOneWidget);
    expect(find.byKey(const Key('admin_user_u2')), findsNothing);
  });

  testWidgets('la home admin enlaza taller y usuarios', (tester) async {
    final auth = FakeAuthRepository();
    addTearDown(auth.dispose);
    await _pump(
      tester,
      const AdminHomePage(),
      overrides: [authRepositoryProvider.overrideWithValue(auth)],
    );

    expect(find.text('Herramientas'), findsOneWidget);
    expect(find.text('Taller de ejercicios'), findsOneWidget);
    expect(find.text('Usuarios y roles'), findsOneWidget);
    expect(find.text('Mi entrenamiento'), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester,
  Widget page, {
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = const Size(440 * 3, 1200 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(theme: AppTheme.dark, home: page),
    ),
  );
  await tester.pumpAndSettle();
}
