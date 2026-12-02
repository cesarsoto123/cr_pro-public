import 'package:flutter/material.dart';

import '../../app/design/app_colors.dart';
import '../../app/design/app_spacing.dart';

/// Flat CRpro card: surface fill, 1 px border, 16 radius and 16 padding.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding, this.onTap});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final resolvedPadding = padding ?? const EdgeInsets.all(AppSpacing.md);

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: resolvedPadding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: resolvedPadding, child: child),
            ),
    );
  }
}
