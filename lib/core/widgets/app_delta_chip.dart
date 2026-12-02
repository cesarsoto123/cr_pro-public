import 'package:flutter/material.dart';

import '../../app/design/app_colors.dart';
import '../../app/design/app_spacing.dart';
import '../../app/design/app_typography.dart';

/// The meaning of a delta: weight is amber, reps are mint and muted is
/// secondary text. The color is never the only indicator because the label
/// always carries the value.
enum DeltaKind { weight, reps, muted }

/// Small pill that shows a weight or reps delta.
class DeltaChip extends StatelessWidget {
  const DeltaChip({super.key, required this.label, required this.kind});

  final String label;
  final DeltaKind kind;

  @override
  Widget build(BuildContext context) {
    final color = switch (kind) {
      DeltaKind.weight => AppColors.record,
      DeltaKind.reps => AppColors.reps,
      DeltaKind.muted => AppColors.textSecondary,
    };
    final background = switch (kind) {
      DeltaKind.weight => AppColors.record.withValues(alpha: 0.12),
      DeltaKind.reps => AppColors.reps.withValues(alpha: 0.12),
      DeltaKind.muted => AppColors.surfaceHigh,
    };
    final borderColor = switch (kind) {
      DeltaKind.weight => AppColors.record.withValues(alpha: 0.32),
      DeltaKind.reps => AppColors.reps.withValues(alpha: 0.32),
      DeltaKind.muted => AppColors.border,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: AppTypography.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
          fontVariations: const [FontVariation('wght', 600)],
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
