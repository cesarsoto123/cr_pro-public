import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/widgets/app_shell.dart';
import 'workout_controller.dart';

/// Keeps the app chrome (bottom nav, top bar or rail) while training.
///
/// The workout pages keep their own app bar and FAB; this shell only adds the
/// navigation chrome so Entrenar no longer feels like a dead end.
class TrainingShell extends ConsumerWidget {
  const TrainingShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasActiveSession = ref.watch(workoutProvider).value != null;

    return AppShell(
      selectedIndex: 2,
      hasActiveSession: hasActiveSession,
      onTrain: () =>
          context.go(hasActiveSession ? '/workout' : '/workout/start'),
      onDestinationSelected: (index) {
        switch (index) {
          case 0:
            context.go('/home');
            break;
          case 1:
            context.go('/progress');
            break;
          case 3:
            context.go('/templates');
            break;
          case 4:
            context.go('/profile');
            break;
        }
      },
      child: ScaffoldMessenger(
        child: MediaQuery.removeViewInsets(
          context: context,
          removeBottom: true,
          child: child,
        ),
      ),
    );
  }
}
