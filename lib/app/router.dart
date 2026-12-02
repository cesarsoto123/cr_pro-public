import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/admin/presentation/admin_exercises_page.dart';
import '../features/admin/presentation/admin_home_page.dart';
import '../features/admin/presentation/admin_users_page.dart';
import '../features/auth/domain/session_state.dart';
import '../features/auth/domain/user_role.dart';
import '../features/auth/presentation/forgot_password_page.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/auth/presentation/password_recovery_controller.dart';
import '../features/auth/presentation/register_page.dart';
import '../features/auth/presentation/reset_password_page.dart';
import '../features/auth/presentation/session_controller.dart';
import '../features/auth/presentation/splash_page.dart';
import '../features/coach/presentation/coach_home_page.dart';
import '../features/exercises/presentation/catalog_page.dart';
import '../features/history/presentation/exercise_progress_page.dart';
import '../features/history/presentation/history_detail_page.dart';
import '../features/history/presentation/history_page.dart';
import '../features/history/presentation/progress_page.dart';
import '../features/history/presentation/progression_page.dart';
import '../features/home/presentation/home_page.dart';
import '../features/profile/presentation/profile_page.dart';
import '../features/routines/presentation/template_editor_page.dart';
import '../features/routines/presentation/template_list_page.dart';
import '../features/workout/presentation/start_workout_page.dart';
import '../features/workout/presentation/training_shell.dart';
import '../features/workout/presentation/workout_page.dart';
import 'not_found_page.dart';
import 'theme.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen<SessionState>(sessionProvider, (_, _) {
    refresh.value++;
  });
  ref.listen<bool>(passwordRecoveryProvider, (_, _) {
    refresh.value++;
  });
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final location = state.matchedLocation;

      if (ref.read(passwordRecoveryProvider)) {
        return location == '/reset-password' ? null : '/reset-password';
      }

      if (session.status == SessionStatus.unknown) {
        return location == '/splash' ? null : '/splash';
      }

      if (!session.isAuthenticated) {
        final isAuthRoute =
            location == '/login' ||
            location == '/register' ||
            location == '/forgot-password' ||
            location == '/reset-password';
        return isAuthRoute ? null : '/login';
      }

      final home = switch (session.role) {
        UserRole.coach => '/coach',
        _ => '/home',
      };

      if (location == '/profile') {
        return session.role == UserRole.coach ? '/coach' : null;
      }

      final allowedPrefixes = switch (session.role) {
        UserRole.admin => const [
          '/admin',
          '/home',
          '/exercises',
          '/templates',
          '/workout',
          '/history',
          '/progress',
        ],
        UserRole.coach => const ['/coach'],
        _ => const [
          '/home',
          '/exercises',
          '/templates',
          '/workout',
          '/history',
          '/progress',
        ],
      };

      if (allowedPrefixes.any(location.startsWith)) {
        return null;
      }

      if (location == '/' ||
          location == '/login' ||
          location == '/register' ||
          location == '/forgot-password' ||
          location == '/reset-password' ||
          location == '/splash') {
        return home;
      }

      return home;
    },
    routes: [
      GoRoute(path: '/', redirect: (_, _) => '/splash'),
      GoRoute(path: '/splash', builder: (_, _) => const SplashPage()),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (_, _) => const ResetPasswordPage(),
      ),
      GoRoute(path: '/home', builder: (_, _) => const HomePage()),
      GoRoute(path: '/progress', builder: (_, _) => const ProgressPage()),
      GoRoute(
        path: '/progress/exercises/:exerciseId',
        builder: (_, state) => ExerciseProgressPage(
          exerciseId: state.pathParameters['exerciseId']!,
          exerciseName: state.extra as String?,
        ),
      ),
      GoRoute(
        path: '/coach',
        builder: (_, _) => _coachLegacy(const CoachHomePage()),
      ),
      GoRoute(
        path: '/coach/clients/:clientId',
        builder: (context, state) {
          final clientId = state.pathParameters['clientId']!;
          return _coachLegacy(
            HistoryPage(
              clientId: clientId,
              legacy: true,
              detailPathBuilder: (sessionId) =>
                  '/coach/clients/$clientId/session/$sessionId',
              onProgression: () =>
                  context.push('/coach/clients/$clientId/progress'),
            ),
          );
        },
      ),
      GoRoute(
        path: '/coach/clients/:clientId/session/:sessionId',
        builder: (_, state) => _coachLegacy(
          HistoryDetailPage(
            sessionId: state.pathParameters['sessionId']!,
            legacy: true,
          ),
        ),
      ),
      GoRoute(
        path: '/coach/clients/:clientId/progress',
        builder: (_, state) => _coachLegacy(
          ProgressionPage(
            clientId: state.pathParameters['clientId']!,
            title: 'Progresión del cliente',
          ),
        ),
      ),
      GoRoute(path: '/admin', builder: (_, _) => const AdminHomePage()),
      GoRoute(
        path: '/admin/exercises',
        builder: (_, _) => const AdminExercisesPage(),
      ),
      GoRoute(path: '/admin/users', builder: (_, _) => const AdminUsersPage()),
      GoRoute(path: '/profile', builder: (_, _) => const ProfilePage()),
      GoRoute(path: '/exercises', builder: (_, _) => const CatalogPage()),
      GoRoute(path: '/templates', builder: (_, _) => const TemplateListPage()),
      GoRoute(
        path: '/templates/new',
        builder: (_, _) => const TemplateEditorPage(),
      ),
      GoRoute(
        path: '/templates/:id',
        builder: (_, state) =>
            TemplateEditorPage(templateId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/workout/start',
        builder: (_, _) => const TrainingShell(child: StartWorkoutPage()),
      ),
      GoRoute(
        path: '/workout',
        builder: (_, _) => const TrainingShell(child: WorkoutPage()),
      ),
      GoRoute(path: '/history', builder: (_, _) => const HistoryPage()),
      GoRoute(path: '/history/progress', redirect: (_, _) => '/progress'),
      GoRoute(
        path: '/history/:id',
        builder: (_, state) =>
            HistoryDetailPage(sessionId: state.pathParameters['id']!),
      ),
    ],
    errorBuilder: (context, state) =>
        NotFoundPage(location: state.uri.toString()),
  );

  ref.onDispose(router.dispose);
  return router;
});

/// Coach keeps the previous light Material experience until its own redesign.
Widget _coachLegacy(Widget child) {
  return Theme(data: AppTheme.legacyLight, child: child);
}
