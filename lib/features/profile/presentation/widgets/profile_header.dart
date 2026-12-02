import 'package:flutter/material.dart';

import '../../../../app/design/app_colors.dart';
import '../../../../app/design/app_spacing.dart';
import '../../../../app/design/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../auth/domain/user_profile.dart';

/// Avatar, name and account metadata for the Perfil surface.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.profile});

  final UserProfile profile;

  String get _initial {
    final trimmed = profile.displayName.trim();
    if (trimmed.isEmpty) return '?';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.borderStrong),
            ),
            child: Text(
              _initial,
              style: AppTypography.display.copyWith(
                fontSize: 26,
                color: AppColors.sky,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mi perfil',
                  style: AppTypography.label.copyWith(
                    fontSize: 10,
                    letterSpacing: 1.1,
                    color: AppColors.sky,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  profile.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.headline.copyWith(
                    fontSize: 24,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${profile.email} · ${profile.role.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
