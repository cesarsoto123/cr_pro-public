import 'package:flutter/material.dart';

import '../../app/design/app_colors.dart';
import '../../app/design/app_spacing.dart';
import '../../app/design/app_typography.dart';

/// Selectable pill. Selected uses a sky tint and border; unselected stays
/// transparent with a hairline border.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? leading;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppColors.sky : AppColors.textSecondary;
    final background = selected
        ? AppColors.sky.withValues(alpha: 0.14)
        : Colors.transparent;
    final borderColor = selected
        ? AppColors.sky.withValues(alpha: 0.55)
        : AppColors.border;

    return Semantics(
      button: onTap != null,
      selected: selected,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: 44,
          minHeight: 44,
          maxHeight: 48,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: leading == null ? AppSpacing.md : 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  border: Border.all(color: borderColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leading != null) ...[
                      Icon(leading, size: 16, color: foreground),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      label,
                      style: AppTypography.secondary.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w600,
                        fontVariations: const [FontVariation('wght', 600)],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
