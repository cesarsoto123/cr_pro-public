import 'package:flutter/material.dart';

import '../../../../app/design/app_spacing.dart';
import '../../../../core/widgets/app_skeleton.dart';

/// Loading shape of the home: header, week line, recent cards and next CTA.
/// Skeletons replace spinners so the screen keeps its structure while loading.
///
/// [includeHeader] is false when the real header (and resume card) are already
/// on screen while only the insights body is loading.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key, this.includeHeader = true});

  final bool includeHeader;

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const Key('home_skeleton'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, AppSpacing.xs, 20, AppSpacing.xl),
      children: [
        if (includeHeader) ...[
          const Row(
            children: [
              AppSkeleton(width: 96, height: 26),
              Spacer(),
              AppSkeleton(
                width: 40,
                height: 40,
                radius: BorderRadius.all(Radius.circular(AppRadii.pill)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
        const AppSkeleton(width: 190, height: 28),
        const SizedBox(height: AppSpacing.xs),
        const AppSkeleton(width: 150, height: 16),
        const SizedBox(height: AppSpacing.md),
        const AppSkeleton(
          height: 150,
          radius: BorderRadius.all(Radius.circular(AppRadii.card)),
        ),
        const SizedBox(height: AppSpacing.lg),
        const AppSkeleton(width: 190, height: 20),
        const SizedBox(height: AppSpacing.sm),
        const AppSkeleton(
          height: 138,
          radius: BorderRadius.all(Radius.circular(AppRadii.card)),
        ),
        const SizedBox(height: AppSpacing.sm),
        const AppSkeleton(
          height: 138,
          radius: BorderRadius.all(Radius.circular(AppRadii.card)),
        ),
        const SizedBox(height: AppSpacing.lg),
        const AppSkeleton(
          height: 184,
          radius: BorderRadius.all(Radius.circular(AppRadii.card)),
        ),
      ],
    );
  }
}
