import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/domain/user_profile.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/profile/presentation/profile_page.dart';
import 'package:cr_pro/features/workout/data/workout_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/fake_auth_repository.dart';
import '../workout/fake_active_session_repository.dart';

const UserProfile _client = UserProfile(
  id: 'user-1',
  email: 'cesar@example.com',
  displayName: 'César',
  role: UserRole.client,
  preferredUnit: WeightUnit.lb,
  isActive: true,
  weeklyGoal: 4,
);

const UserProfile _admin = UserProfile(
  id: 'admin-1',
  email: 'admin@example.com',
  displayName: 'César Admin',
  role: UserRole.admin,
  preferredUnit: WeightUnit.kg,
  isActive: true,
  weeklyGoal: 3,
);

void main() {
  testWidgets('muestra cabecera, preferencias y acerca de', (tester) async {
    await _pumpProfile(tester, profile: _client);

    expect(find.text('Mi perfil'), findsOneWidget);
    expect(find.text('César'), findsWidgets);
    expect(find.text('cesar@example.com · Cliente'), findsOneWidget);
    expect(find.byKey(const Key('profile_name')), findsOneWidget);
    expect(find.text('lb'), findsOneWidget);
    expect(find.text('4 entrenos por semana'), findsOneWidget);
    expect(find.byKey(const Key('profile_about')), findsOneWidget);
    expect(find.textContaining('Versión 1.0.0'), findsOneWidget);
    expect(find.byKey(const Key('profile_workshop')), findsNothing);
    expect(find.byKey(const Key('profile_users')), findsNothing);
    expect(find.byKey(const Key('app_nav_profile_active')), findsOneWidget);
  });

  testWidgets('guarda unidad y meta sin perder el nombre', (tester) async {
    final harness = await _pumpProfile(tester, profile: _client);

    await tester.enterText(
      find.byKey(const Key('profile_name')),
      'César Actualizado',
    );
    await tester.tap(find.byKey(const Key('profile_unit_kg')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('profile_weekly_goal_increase')),
    );
    await tester.tap(find.byKey(const Key('profile_weekly_goal_increase')));
    await tester.pumpAndSettle();
    expect(find.text('5 entrenos por semana'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('profile_save')));
    await tester.tap(find.byKey(const Key('profile_save')));
    await tester.pumpAndSettle();

    expect(find.text('Perfil actualizado.'), findsOneWidget);
    expect(harness.auth.profile.displayName, 'César Actualizado');
    expect(harness.auth.profile.preferredUnit, WeightUnit.kg);
    expect(harness.auth.profile.weeklyGoal, 5);
    expect(
      tester.widget<TextFormField>(find.byKey(const Key('profile_name'))),
      isNotNull,
    );
    expect(find.text('César Actualizado'), findsWidgets);
  });

  testWidgets('el admin ve taller y usuarios, y abre sus rutas', (
    tester,
  ) async {
    final harness = await _pumpProfile(tester, profile: _admin);

    expect(find.byKey(const Key('profile_workshop')), findsOneWidget);
    expect(find.byKey(const Key('profile_users')), findsOneWidget);
    expect(find.textContaining('herramienta heredada'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('profile_workshop')));
    await tester.tap(find.byKey(const Key('profile_workshop')));
    await tester.pumpAndSettle();
    expect(find.text('admin-exercises-screen'), findsOneWidget);

    harness.router.go('/profile');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('profile_users')));
    await tester.tap(find.byKey(const Key('profile_users')));
    await tester.pumpAndSettle();
    expect(find.text('admin-users-screen'), findsOneWidget);
  });

  testWidgets('cerrar sesión limpia la sesión', (tester) async {
    final harness = await _pumpProfile(tester, profile: _client);

    await tester.ensureVisible(find.byKey(const Key('profile_signout')));
    await tester.tap(find.byKey(const Key('profile_signout')));
    await tester.pump();

    expect(harness.auth.currentUserId, isNull);
  });
}

Future<({FakeAuthRepository auth, GoRouter router})> _pumpProfile(
  WidgetTester tester, {
  required UserProfile profile,
}) async {
  tester.view.physicalSize = const Size(440 * 3, 1600 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final auth = FakeAuthRepository(profile: profile, initialUserId: profile.id);
  addTearDown(auth.dispose);

  final router = GoRouter(
    initialLocation: '/profile',
    routes: [
      GoRoute(path: '/profile', builder: (_, _) => const ProfilePage()),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('home-screen')),
      ),
      GoRoute(
        path: '/progress',
        builder: (_, _) => const Scaffold(body: Text('progress-screen')),
      ),
      GoRoute(
        path: '/templates',
        builder: (_, _) => const Scaffold(body: Text('routines-screen')),
      ),
      GoRoute(
        path: '/workout/start',
        builder: (_, _) => const Scaffold(body: Text('train-screen')),
      ),
      GoRoute(
        path: '/admin/exercises',
        builder: (_, _) => const Scaffold(body: Text('admin-exercises-screen')),
      ),
      GoRoute(
        path: '/admin/users',
        builder: (_, _) => const Scaffold(body: Text('admin-users-screen')),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        activeSessionRepositoryProvider.overrideWithValue(
          FakeActiveSessionRepository(),
        ),
      ],
      child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  return (auth: auth, router: router);
}
