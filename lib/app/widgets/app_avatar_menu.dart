import 'package:flutter/material.dart';

import '../../core/widgets/app_sheet.dart';
import '../design/app_colors.dart';
import '../design/app_spacing.dart';
import '../design/app_typography.dart';

/// Circular avatar with the user's initial. Tapping it opens the account menu:
/// profile, admin shortcuts and sign out.
class AppAvatarMenu extends StatelessWidget {
  const AppAvatarMenu({
    super.key,
    required this.displayName,
    required this.isAdmin,
    required this.onProfile,
    required this.onWorkshop,
    required this.onUsers,
    required this.onSignOut,
  });

  final String displayName;
  final bool isAdmin;
  final VoidCallback onProfile;
  final VoidCallback onWorkshop;
  final VoidCallback onUsers;
  final VoidCallback onSignOut;

  String get _initial {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return '?';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  Future<void> _openMenu(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.bg.withValues(alpha: 0.72),
      builder: (sheetContext) {
        void select(VoidCallback callback) {
          Navigator.of(sheetContext).pop();
          callback();
        }

        return AppSheet(
          title: 'Cuenta',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MenuItem(
                key: const Key('app_avatar_profile'),
                icon: Icons.person_outline,
                label: 'Mi perfil',
                onTap: () => select(onProfile),
              ),
              if (isAdmin)
                _MenuItem(
                  key: const Key('app_avatar_workshop'),
                  icon: Icons.build_outlined,
                  label: 'Taller de ejercicios',
                  onTap: () => select(onWorkshop),
                ),
              if (isAdmin)
                _MenuItem(
                  key: const Key('app_avatar_users'),
                  icon: Icons.group_outlined,
                  label: 'Usuarios y roles',
                  onTap: () => select(onUsers),
                ),
              const Divider(height: 1),
              _MenuItem(
                key: const Key('app_avatar_signout'),
                icon: Icons.logout_outlined,
                label: 'Cerrar sesión',
                onTap: () => select(onSignOut),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: const Key('app_avatar'),
      button: true,
      focusable: true,
      label: 'Abrir menú de cuenta',
      onTap: () => _openMenu(context),
      excludeSemantics: true,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _openMenu(context),
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.borderStrong),
                ),
                child: Text(
                  _initial,
                  style: AppTypography.title.copyWith(
                    fontSize: 16,
                    color: AppColors.sky,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.control),
        highlightColor: AppColors.surfaceHigh,
        splashColor: AppColors.surfaceHigh,
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              Icon(icon, size: 22, color: AppColors.textSecondary),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
