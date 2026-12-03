import 'dart:async';

import 'package:cr_pro/app/app.dart';
import 'package:cr_pro/core/errors/app_error.dart';
import 'package:cr_pro/core/services/notification_providers.dart';
import 'package:cr_pro/features/auth/data/auth_providers.dart';
import 'package:cr_pro/features/auth/domain/user_profile.dart';
import 'package:cr_pro/features/auth/domain/user_role.dart';
import 'package:cr_pro/features/auth/domain/weight_unit.dart';
import 'package:cr_pro/features/auth/presentation/session_controller.dart';
import 'package:cr_pro/features/home/data/home_providers.dart';
import 'package:cr_pro/features/home/domain/home_insights.dart';
import 'package:cr_pro/features/routines/data/routine_providers.dart';
import 'package:cr_pro/features/workout/data/workout_providers.dart';
import 'package:cr_pro/features/workout/domain/workout_models.dart';
import 'package:cr_pro/features/workout/presentation/workout_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'features/auth/fake_auth_repository.dart';
import 'features/home/fake_home_repository.dart';
import 'features/home/home_insights_test_helpers.dart'
    show FakeHomeInsightsCache;
import 'features/routines/fake_routine_repository.dart';
import 'features/workout/fake_active_session_repository.dart';
import 'features/workout/fake_notification_scheduler.dart';

const UserProfile _clientProfile = UserProfile(
  id: 'user-1',
  email: 'cliente@example.com',
  displayName: 'Cliente Demo',
  role: UserRole.client,
  preferredUnit: WeightUnit.lb,
  isActive: true,
);

const UserProfile _adminProfile = UserProfile(
  id: 'admin-1',
  email: 'admin@example.com',
  displayName: 'Admin Demo',
  role: UserRole.admin,
  preferredUnit: WeightUnit.kg,
  isActive: true,
);

const UserProfile _otherProfile = UserProfile(
  id: 'user-2',
  email: 'otra@example.com',
  displayName: 'Otra Persona',
  role: UserRole.client,
  preferredUnit: WeightUnit.kg,
  isActive: true,
  weeklyGoal: 4,
);

const UserProfile _suspendedProfile = UserProfile(
  id: 'user-2',
  email: 'suspendido@example.com',
  displayName: 'Suspendido',
  role: UserRole.client,
  preferredUnit: WeightUnit.lb,
  isActive: false,
);

Future<FakeAuthRepository> _pumpApp(
  WidgetTester tester, {
  UserProfile profile = _clientProfile,
  AppError? signInError,
  bool requiresEmailConfirmation = false,
  FakeRoutineRepository? routines,
  HomeInsights? homeInsights,
}) async {
  final repository = FakeAuthRepository(
    profile: profile,
    signInError: signInError,
    requiresEmailConfirmation: requiresEmailConfirmation,
  );
  addTearDown(repository.dispose);
  final routineRepository = routines ?? FakeRoutineRepository();
  final homeRepository = FakeHomeRepository(insights: homeInsights);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        routineRepositoryProvider.overrideWithValue(routineRepository),
        homeRepositoryProvider.overrideWithValue(homeRepository),
        activeSessionRepositoryProvider.overrideWithValue(
          FakeActiveSessionRepository(),
        ),
      ],
      child: const CrProApp(),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

Future<void> _submitLogin(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('login_email')),
    'cliente@example.com',
  );
  await tester.enterText(find.byKey(const Key('login_password')), 'Password1');
  await tester.tap(find.byKey(const Key('login_submit')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('muestra el login cuando no hay sesión', (tester) async {
    await _pumpApp(tester);

    expect(find.text('¡Bienvenido!'), findsOneWidget);
    expect(find.byKey(const Key('login_email')), findsOneWidget);
    expect(find.byKey(const Key('login_password')), findsOneWidget);
  });

  testWidgets('inicia sesión y navega a la nueva home', (tester) async {
    await _pumpApp(tester);
    await _submitLogin(tester);

    expect(find.text('Hola, Cliente Demo'), findsOneWidget);
    expect(find.textContaining('Semana'), findsOneWidget);
    expect(find.text('Últimos 3 entrenos'), findsOneWidget);
    expect(find.byKey(const Key('week_line')), findsOneWidget);
    expect(find.byKey(const Key('recent_session_session-1')), findsOneWidget);
  });

  testWidgets('muestra la siguiente rutina en la home', (tester) async {
    await _pumpApp(
      tester,
      homeInsights: buildTestHomeInsights(
        nextRoutineTitle: 'Rutina Fuerza Empuje',
      ),
    );
    await _submitLogin(tester);

    await tester.scrollUntilVisible(
      find.text('Siguiente'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Siguiente'), findsOneWidget);
    expect(find.text('Rutina Fuerza Empuje'), findsOneWidget);
    expect(find.byKey(const Key('next_start')), findsOneWidget);
    expect(find.byKey(const Key('next_workout_card')), findsOneWidget);
  });

  testWidgets('muestra error cuando las credenciales fallan', (tester) async {
    await _pumpApp(
      tester,
      signInError: const AuthError('Correo o contraseña incorrectos.'),
    );
    await _submitLogin(tester);

    expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
  });

  testWidgets('bloquea una cuenta suspendida', (tester) async {
    await _pumpApp(tester, profile: _suspendedProfile);
    await _submitLogin(tester);

    expect(find.textContaining('Cuenta suspendida'), findsOneWidget);
  });

  testWidgets('el admin aterriza en la nueva home y abre el menú admin', (
    tester,
  ) async {
    await _pumpApp(tester, profile: _adminProfile);
    await _submitLogin(tester);

    expect(find.text('CRpro Admin'), findsNothing);
    expect(find.text('Hola, Admin Demo'), findsOneWidget);

    await tester.tap(find.byKey(const Key('app_avatar')));
    await tester.pumpAndSettle();

    expect(find.text('Taller de ejercicios'), findsOneWidget);
    expect(find.text('Usuarios y roles'), findsOneWidget);
  });

  testWidgets('registra una cuenta y navega a la nueva home', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.byKey(const Key('login_register')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('register_name')),
      'Nuevo Cliente',
    );
    await tester.enterText(
      find.byKey(const Key('register_email')),
      'nuevo@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('register_password')),
      'Password1',
    );
    await tester.enterText(
      find.byKey(const Key('register_confirm')),
      'Password1',
    );
    await tester.tap(find.byKey(const Key('register_submit')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Semana'), findsOneWidget);
    expect(find.text('Últimos 3 entrenos'), findsOneWidget);
    expect(find.byKey(const Key('week_line')), findsOneWidget);
    expect(find.byKey(const Key('recent_session_session-1')), findsOneWidget);
  });

  testWidgets('muestra aviso cuando se requiere confirmar el correo', (
    tester,
  ) async {
    await _pumpApp(tester, requiresEmailConfirmation: true);

    await tester.tap(find.byKey(const Key('login_register')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('register_name')),
      'Nuevo Cliente',
    );
    await tester.enterText(
      find.byKey(const Key('register_email')),
      'nuevo@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('register_password')),
      'Password1',
    );
    await tester.enterText(
      find.byKey(const Key('register_confirm')),
      'Password1',
    );
    await tester.tap(find.byKey(const Key('register_submit')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Revisa tu correo'), findsOneWidget);
  });

  testWidgets('edita el perfil y guarda la unidad y la meta semanal', (
    tester,
  ) async {
    final repository = await _pumpApp(tester);
    await _submitLogin(tester);

    await tester.tap(find.byKey(const Key('app_avatar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('app_avatar_profile')));
    await tester.pumpAndSettle();

    expect(find.text('Mi perfil'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('profile_name')),
      'Nombre Actualizado',
    );
    await tester.tap(find.text('kg'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('profile_weekly_goal_increase')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile_weekly_goal_increase')));
    await tester.pumpAndSettle();
    expect(find.text('5 entrenos por semana'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('profile_save')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile_save')));
    await tester.pumpAndSettle();

    expect(find.text('Perfil actualizado.'), findsOneWidget);
    expect(repository.profile.displayName, 'Nombre Actualizado');
    expect(repository.profile.preferredUnit, WeightUnit.kg);
    expect(repository.profile.weeklyGoal, 5);
  });

  testWidgets('cerrar sesión limpia la sesión activa del dispositivo', (
    tester,
  ) async {
    final repository = FakeAuthRepository(
      profile: _clientProfile,
      initialUserId: _clientProfile.id,
    );
    addTearDown(repository.dispose);
    final sessions = FakeActiveSessionRepository()
      ..session = ActiveSession(
        clientSessionId: 'active-1',
        title: 'Pierna',
        userId: _clientProfile.id,
        startedAtMs: DateTime.now().millisecondsSinceEpoch,
        exercises: const [
          ActiveExercise(
            exerciseId: 'e1',
            name: 'Press de banca',
            sortOrder: 1,
            sets: [ActiveSet(setNumber: 1)],
          ),
        ],
      );
    final cache = FakeHomeInsightsCache();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(repository),
          activeSessionRepositoryProvider.overrideWithValue(sessions),
          notificationSchedulerProvider.overrideWithValue(
            FakeNotificationScheduler(),
          ),
          routineRepositoryProvider.overrideWithValue(FakeRoutineRepository()),
          homeRepositoryProvider.overrideWithValue(FakeHomeRepository()),
          homeInsightsCacheProvider.overrideWithValue(cache),
        ],
        child: const CrProApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home_resume')), findsOneWidget);

    await tester.tap(find.byKey(const Key('app_avatar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('app_avatar_signout')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_email')), findsOneWidget);
    expect(sessions.session, isNull);
  });

  testWidgets('una pérdida de sesión no borra el entreno activo', (
    tester,
  ) async {
    final repository = FakeAuthRepository(
      profile: _clientProfile,
      initialUserId: _clientProfile.id,
    );
    addTearDown(repository.dispose);
    final sessions = FakeActiveSessionRepository()
      ..session = ActiveSession(
        clientSessionId: 'active-2',
        title: 'Pierna',
        userId: _clientProfile.id,
        startedAtMs: DateTime.now().millisecondsSinceEpoch,
        exercises: const [
          ActiveExercise(
            exerciseId: 'e1',
            name: 'Press de banca',
            sortOrder: 1,
            sets: [ActiveSet(setNumber: 1)],
          ),
        ],
      );
    final cache = FakeHomeInsightsCache();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(repository),
          activeSessionRepositoryProvider.overrideWithValue(sessions),
          notificationSchedulerProvider.overrideWithValue(
            FakeNotificationScheduler(),
          ),
          routineRepositoryProvider.overrideWithValue(FakeRoutineRepository()),
          homeRepositoryProvider.overrideWithValue(FakeHomeRepository()),
          homeInsightsCacheProvider.overrideWithValue(cache),
        ],
        child: const CrProApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home_resume')), findsOneWidget);

    repository.emitSignedOut();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login_email')), findsOneWidget);
    expect(sessions.session, isNotNull);

    repository.profile = _otherProfile;
    await repository.signInWithPassword(
      email: _otherProfile.email,
      password: 'Password1',
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home_resume')), findsNothing);
    expect(sessions.session, isNull);
  });

  testWidgets('una sesión legacy se reclama y conserva dueño al editar', (
    tester,
  ) async {
    final repository = FakeAuthRepository(
      profile: _clientProfile,
      initialUserId: _clientProfile.id,
    );
    addTearDown(repository.dispose);
    final sessions = FakeActiveSessionRepository()
      ..session = ActiveSession(
        clientSessionId: 'legacy-1',
        title: 'Pierna',
        startedAtMs: DateTime.now().millisecondsSinceEpoch,
        exercises: const [
          ActiveExercise(
            exerciseId: 'e1',
            name: 'Press de banca',
            sortOrder: 1,
            sets: [ActiveSet(setNumber: 1, weightKg: 40, reps: 8)],
          ),
        ],
      );
    final cache = FakeHomeInsightsCache();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(repository),
          activeSessionRepositoryProvider.overrideWithValue(sessions),
          notificationSchedulerProvider.overrideWithValue(
            FakeNotificationScheduler(),
          ),
          routineRepositoryProvider.overrideWithValue(FakeRoutineRepository()),
          homeRepositoryProvider.overrideWithValue(FakeHomeRepository()),
          homeInsightsCacheProvider.overrideWithValue(cache),
        ],
        child: const CrProApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(sessions.session?.userId, _clientProfile.id);

    final container = ProviderScope.containerOf(
      tester.element(find.byKey(const Key('home_resume'))),
    );
    await container.read(workoutProvider.notifier).toggleSet('e1', 1, true);
    await tester.pumpAndSettle();

    expect(sessions.session?.userId, _clientProfile.id);

    repository.emitSignedOut();
    await tester.pumpAndSettle();
    repository.profile = _otherProfile;
    await repository.signInWithPassword(
      email: _otherProfile.email,
      password: 'Password1',
    );
    await tester.pumpAndSettle();

    expect(sessions.session, isNull);
  });

  testWidgets('un logout explícito durante el reclamo no revive la sesión', (
    tester,
  ) async {
    final repository = FakeAuthRepository(
      profile: _clientProfile,
      initialUserId: _clientProfile.id,
    );
    addTearDown(repository.dispose);
    final sessions = _BlockingSaveRepository()
      ..session = ActiveSession(
        clientSessionId: 'legacy-2',
        title: 'Pierna',
        startedAtMs: DateTime.now().millisecondsSinceEpoch,
        exercises: const [
          ActiveExercise(
            exerciseId: 'e1',
            name: 'Press de banca',
            sortOrder: 1,
            sets: [ActiveSet(setNumber: 1)],
          ),
        ],
      );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(repository),
          activeSessionRepositoryProvider.overrideWithValue(sessions),
          notificationSchedulerProvider.overrideWithValue(
            FakeNotificationScheduler(),
          ),
          routineRepositoryProvider.overrideWithValue(FakeRoutineRepository()),
          homeRepositoryProvider.overrideWithValue(FakeHomeRepository()),
          homeInsightsCacheProvider.overrideWithValue(FakeHomeInsightsCache()),
        ],
        child: const CrProApp(),
      ),
    );
    await sessions.saveStarted.future;

    final container = ProviderScope.containerOf(
      tester.element(find.byType(CrProApp)),
    );
    await container.read(sessionProvider.notifier).signOut();
    sessions.releaseSave();
    await tester.pumpAndSettle();

    expect(sessions.session, isNull);
    expect(find.byKey(const Key('login_email')), findsOneWidget);
  });

  testWidgets('abre la sesión activa al tocar una notificación', (
    tester,
  ) async {
    final repository = FakeAuthRepository(profile: _clientProfile);
    addTearDown(repository.dispose);
    final sessions = FakeActiveSessionRepository();
    final scheduler = FakeNotificationScheduler();
    final routines = FakeRoutineRepository();

    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        activeSessionRepositoryProvider.overrideWithValue(sessions),
        notificationSchedulerProvider.overrideWithValue(scheduler),
        routineRepositoryProvider.overrideWithValue(routines),
        homeRepositoryProvider.overrideWithValue(FakeHomeRepository()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const CrProApp()),
    );
    await tester.pumpAndSettle();
    await _submitLogin(tester);

    container.read(notificationTapProvider.notifier).setPayload('rest_timer');
    await tester.pumpAndSettle();

    expect(find.text('No hay una sesión activa.'), findsOneWidget);
  });

  testWidgets('un admin también abre el entrenamiento desde una notificación', (
    tester,
  ) async {
    final repository = FakeAuthRepository(profile: _adminProfile);
    addTearDown(repository.dispose);
    final sessions = FakeActiveSessionRepository();
    final scheduler = FakeNotificationScheduler();
    final routines = FakeRoutineRepository();

    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        activeSessionRepositoryProvider.overrideWithValue(sessions),
        notificationSchedulerProvider.overrideWithValue(scheduler),
        routineRepositoryProvider.overrideWithValue(routines),
        homeRepositoryProvider.overrideWithValue(FakeHomeRepository()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const CrProApp()),
    );
    await tester.pumpAndSettle();
    await _submitLogin(tester);

    container.read(notificationTapProvider.notifier).setPayload('rest_timer');
    await tester.pumpAndSettle();

    expect(find.text('No hay una sesión activa.'), findsOneWidget);
  });
}

class _BlockingSaveRepository extends FakeActiveSessionRepository {
  final saveStarted = Completer<void>();
  final _release = Completer<void>();

  void releaseSave() => _release.complete();

  @override
  Future<void> save(ActiveSession session) async {
    saveCount++;
    if (!saveStarted.isCompleted) {
      saveStarted.complete();
    }
    await _release.future;
    this.session = session;
  }
}
