import 'package:cr_pro/app/theme.dart';
import 'package:cr_pro/app/widgets/app_bottom_nav.dart';
import 'package:cr_pro/app/widgets/app_nav_rail.dart';
import 'package:cr_pro/app/widgets/app_top_bar.dart';
import 'package:cr_pro/core/services/notification_providers.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/domain/user_profile.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/workout/data/workout_providers.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/presentation/training_shell.dart';
import 'package:cr_pro/features/workout/presentation/workout_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/fake_auth_repository.dart';
import 'fake_active_session_repository.dart';
import 'fake_ghost_repository.dart';
import 'fake_notification_scheduler.dart';

const UserProfile _profile = UserProfile(
  id: 'user-1',
  email: 'cliente@example.com',
  displayName: 'Cliente Demo',
  role: UserRole.client,
  preferredUnit: WeightUnit.kg,
  isActive: true,
);

void main() {
  testWidgets('muestra la bottom nav y navega a los destinos', (tester) async {
    final harness = _Harness(initialLocation: '/workout', hasSession: true);
    addTearDown(harness.dispose);
    await harness.pump(tester);

    expect(find.byType(AppBottomNav), findsOneWidget);
    expect(find.text('workout-shell'), findsOneWidget);
    expect(find.byKey(const Key('app_nav_home_active')), findsNothing);

    await tester.tap(find.byKey(const Key('app_nav_progress')));
    await tester.pumpAndSettle();

    expect(find.text('progress-screen'), findsOneWidget);
  });

  testWidgets('el centro reanuda sin reiniciar la sesión', (tester) async {
    final harness = _Harness(initialLocation: '/workout', hasSession: true);
    addTearDown(harness.dispose);
    await harness.pump(tester);

    final before = _sessionId(tester);
    await tester.tap(find.byKey(const Key('app_nav_train')));
    await tester.pumpAndSettle();

    expect(_sessionId(tester), before);
    expect(find.text('workout-shell'), findsOneWidget);
  });

  testWidgets('la sesión activa se refleja en la barra', (tester) async {
    final harness = _Harness(initialLocation: '/workout', hasSession: true);
    addTearDown(harness.dispose);
    await harness.pump(tester);

    expect(find.byKey(const Key('app_nav_train_active')), findsOneWidget);
  });

  testWidgets('sin sesión el centro abre el inicio de entrenamiento', (
    tester,
  ) async {
    final harness = _Harness(initialLocation: '/workout', hasSession: false);
    addTearDown(harness.dispose);
    await harness.pump(tester);

    await tester.tap(find.byKey(const Key('app_nav_train')));
    await tester.pumpAndSettle();

    expect(find.text('start-shell'), findsOneWidget);
  });

  testWidgets('muestra la navegación en el inicio de entrenamiento', (
    tester,
  ) async {
    final harness = _Harness(
      initialLocation: '/workout/start',
      hasSession: false,
    );
    addTearDown(harness.dispose);
    await harness.pump(tester);

    expect(find.byType(AppBottomNav), findsOneWidget);
    expect(find.text('start-shell'), findsOneWidget);
  });

  testWidgets('en medio usa la top bar', (tester) async {
    final harness = _Harness(
      initialLocation: '/workout',
      hasSession: true,
      width: 800,
    );
    addTearDown(harness.dispose);
    await harness.pump(tester);

    expect(find.byType(AppTopBar), findsOneWidget);
    expect(find.text('workout-shell'), findsOneWidget);
  });

  testWidgets('en expandido usa el rail', (tester) async {
    final harness = _Harness(
      initialLocation: '/workout',
      hasSession: true,
      width: 1200,
    );
    addTearDown(harness.dispose);
    await harness.pump(tester);

    expect(find.byType(AppNavRail), findsOneWidget);
    expect(find.text('workout-shell'), findsOneWidget);
  });

  testWidgets('muestra una sola SnackBar con Scaffolds anidados', (
    tester,
  ) async {
    final harness = _Harness(
      initialLocation: '/workout',
      hasSession: true,
      workoutChild: const _SnackbarProbe(),
    );
    addTearDown(harness.dispose);
    await harness.pump(tester);

    await tester.tap(find.text('show-snackbar'));
    await tester.pump();

    expect(find.text('hola'), findsOneWidget);
  });

  testWidgets('elimina el inset inferior para el Scaffold interior', (
    tester,
  ) async {
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    final harness = _Harness(
      initialLocation: '/workout',
      hasSession: true,
      workoutChild: Builder(
        builder: (context) =>
            Text('inset-${MediaQuery.of(context).viewInsets.bottom}'),
      ),
    );
    addTearDown(harness.dispose);
    await harness.pump(tester);

    expect(find.text('inset-0.0'), findsOneWidget);
  });
}

String? _sessionId(WidgetTester tester) {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(TrainingShell)),
  );
  return container.read(workoutProvider).value?.clientSessionId;
}

class _Harness {
  _Harness({
    required String initialLocation,
    required bool hasSession,
    Widget? workoutChild,
    this.width = 440,
  }) {
    sessions.session = hasSession ? _session() : null;
    auth = FakeAuthRepository(profile: _profile, initialUserId: _profile.id);
    router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: '/workout',
          builder: (_, _) =>
              TrainingShell(child: workoutChild ?? const Text('workout-shell')),
        ),
        GoRoute(
          path: '/workout/start',
          builder: (_, _) => const TrainingShell(child: Text('start-shell')),
        ),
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
          builder: (_, _) => const Scaffold(body: Text('templates-screen')),
        ),
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('profile-screen')),
        ),
      ],
    );
  }

  final FakeActiveSessionRepository sessions = FakeActiveSessionRepository();
  final FakeNotificationScheduler scheduler = FakeNotificationScheduler();
  final FakeGhostRepository ghosts = FakeGhostRepository();
  final double width;
  late final FakeAuthRepository auth;
  late final GoRouter router;

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = Size(width * 3, 1200 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          activeSessionRepositoryProvider.overrideWithValue(sessions),
          notificationSchedulerProvider.overrideWithValue(scheduler),
          ghostRepositoryProvider.overrideWithValue(ghosts),
          authRepositoryProvider.overrideWithValue(auth),
        ],
        child: MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  void dispose() {
    router.dispose();
    auth.dispose();
  }
}

class _SnackbarProbe extends StatelessWidget {
  const _SnackbarProbe();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () =>
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('hola'))),
            child: const Text('show-snackbar'),
          ),
        ),
      ),
    );
  }
}

ActiveSession _session() {
  return const ActiveSession(
    clientSessionId: 'session-1',
    title: 'Entrenamiento libre',
    userId: 'user-1',
    startedAtMs: 1000,
    exercises: [],
  );
}
