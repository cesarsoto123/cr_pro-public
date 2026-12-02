import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/session_controller.dart';

class SessionActions extends ConsumerWidget {
  const SessionActions({super.key, this.showProfile = true});

  final bool showProfile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showProfile)
          IconButton(
            onPressed: () => context.go('/profile'),
            icon: const Icon(Icons.person_outline),
            tooltip: 'Mi perfil',
          ),
        IconButton(
          onPressed: () async {
            await ref.read(sessionProvider.notifier).signOut();
          },
          icon: const Icon(Icons.logout),
          tooltip: 'Cerrar sesión',
        ),
      ],
    );
  }
}
