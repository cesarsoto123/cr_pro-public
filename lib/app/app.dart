import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/notification_providers.dart';
import '../features/auth/domain/session_state.dart';
import '../features/auth/domain/user_role.dart';
import '../features/auth/presentation/session_controller.dart';
import '../features/workout/data/workout_notification_providers.dart';
import 'router.dart';
import 'session_cleanup.dart';
import 'theme.dart';

class CrProApp extends ConsumerStatefulWidget {
  const CrProApp({super.key});

  @override
  ConsumerState<CrProApp> createState() => _CrProAppState();
}

class _CrProAppState extends ConsumerState<CrProApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handlePendingNotificationTap();
    });
  }

  void _handlePendingNotificationTap() {
    if (!mounted) {
      return;
    }

    final payload = ref.read(notificationTapProvider);
    if (payload == null) {
      return;
    }

    final session = ref.read(sessionProvider);
    if (!session.isAuthenticated) {
      return;
    }

    ref.read(notificationTapProvider.notifier).clear();
    if (session.role != UserRole.client && session.role != UserRole.admin) {
      return;
    }

    ref.read(routerProvider).go('/workout');
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    ref.watch(workoutNotificationCoordinatorProvider);

    ref.listen<String?>(notificationTapProvider, (_, next) {
      if (next != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _handlePendingNotificationTap();
        });
      }
    });
    ref.listen<SessionState>(sessionProvider, (previous, next) {
      if (previous?.isAuthenticated == true && !next.isAuthenticated) {
        clearUserScopedState(
          ref,
          userId: previous?.profile?.id,
          clearActiveSession: next.explicitSignOut,
        );
      } else if (next.isAuthenticated && previous?.isAuthenticated != true) {
        enforceActiveSessionOwner(ref, next.profile?.id);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handlePendingNotificationTap();
      });
    });

    return MaterialApp.router(
      title: 'CRpro',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router,
    );
  }
}
