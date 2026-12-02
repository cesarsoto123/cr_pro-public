import 'package:flutter/material.dart';

import '../design/app_colors.dart';
import '../design/app_typography.dart';

/// CRpro wordmark: "CR" in ink and "pro" in the sky→violet gradient.
class AppWordmark extends StatelessWidget {
  const AppWordmark({super.key, this.fontSize = 24});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.title.copyWith(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      fontVariations: const [FontVariation('wght', 800)],
      letterSpacing: -0.5,
    );

    return Semantics(
      label: 'CRpro',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('CR', style: style.copyWith(color: AppColors.text)),
            ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.sky, AppColors.violet],
              ).createShader(bounds),
              child: Text('pro', style: style.copyWith(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
