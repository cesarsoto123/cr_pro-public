import 'package:flutter/material.dart';

import '../../app/design/app_colors.dart';
import '../../app/design/app_spacing.dart';
import '../../app/design/app_typography.dart';

/// Bottom-sheet content: elevated background, 24 top radius, handle, title,
/// child and optional primary/secondary actions.
class AppSheet extends StatelessWidget {
  const AppSheet({
    super.key,
    required this.title,
    required this.child,
    this.actions,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final sheetActions = actions;

    return Material(
      color: AppColors.bgElevated,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadii.sheet),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderStrong,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                style: AppTypography.title.copyWith(color: AppColors.text),
              ),
              const SizedBox(height: AppSpacing.md),
              Flexible(child: SingleChildScrollView(child: child)),
              if (sheetActions != null && sheetActions.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (
                      var index = 0;
                      index < sheetActions.length;
                      index++
                    ) ...[
                      if (index > 0) const SizedBox(height: AppSpacing.sm),
                      sheetActions[index],
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
