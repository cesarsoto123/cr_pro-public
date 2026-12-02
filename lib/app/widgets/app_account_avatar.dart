import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/user_role.dart';
import '../../features/auth/presentation/session_controller.dart';
import 'app_avatar_menu.dart';

/// Account avatar wired to the app routes and session actions.
///
/// Kept separate from [AppAvatarMenu] so the shell and the compact home header
/// share the same behavior.
class AppAccountAvatar extends ConsumerWidget {
  const AppAccountAvatar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(sessionProvider).profile;
    if (profile == null) {
      return const SizedBox(width: 48, height: 48);
    }

    return AppAvatarMenu(
      displayName: profile.displayName,
      isAdmin: profile.role == UserRole.admin,
      onProfile: () => context.go('/profile'),
      onWorkshop: () => context.push('/admin/exercises'),
      onUsers: () => context.push('/admin/users'),
      onSignOut: () => ref.read(sessionProvider.notifier).signOut(),
    );
  }
}
