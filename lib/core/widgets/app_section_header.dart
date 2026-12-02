import 'package:flutter/material.dart';

import '../../app/design/app_colors.dart';
import '../../app/design/app_spacing.dart';
import '../../app/design/app_typography.dart';

/// Section title with an optional trailing text action, such as "Ver todos".
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final actionLabel = action;

    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.title.copyWith(color: AppColors.text),
            ),
          ),
        ),
        if (actionLabel != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.sky,
              disabledForegroundColor: AppColors.textTertiary,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              minimumSize: const Size(44, 44),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: AppTypography.button.copyWith(fontSize: 14),
            ),
            child: Text(actionLabel),
          ),
      ],
    );
  }
}
