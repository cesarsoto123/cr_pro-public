import 'package:flutter/material.dart';

import '../../app/design/app_colors.dart';
import '../../app/design/app_spacing.dart';

/// Skeleton block with a slow 1.4 s opacity pulse.
class AppSkeleton extends StatefulWidget {
  const AppSkeleton({super.key, this.height = 16, this.width, this.radius});

  final double height;
  final double? width;
  final BorderRadius? radius;

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton> {
  static const Duration _pulseDuration = Duration(milliseconds: 1400);

  bool _bright = false;

  @override
  Widget build(BuildContext context) {
    final block = Container(
      height: widget.height,
      width: widget.width,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: widget.radius ?? BorderRadius.circular(AppRadii.control),
      ),
    );

    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (disableAnimations) {
      return Opacity(opacity: 0.75, child: block);
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
        begin: _bright ? 0.45 : 0.9,
        end: _bright ? 0.9 : 0.45,
      ),
      duration: _pulseDuration,
      curve: Curves.easeInOut,
      onEnd: () {
        if (!mounted) return;
        setState(() => _bright = !_bright);
      },
      builder: (context, opacity, child) =>
          Opacity(opacity: opacity, child: child),
      child: block,
    );
  }
}
