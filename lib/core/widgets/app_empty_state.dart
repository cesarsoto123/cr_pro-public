import 'package:flutter/material.dart';

import '../../app/design/app_colors.dart';
import '../../app/design/app_spacing.dart';
import '../../app/design/app_typography.dart';

/// Centered empty state with a drawn ascending line (or an optional icon),
/// title, body and CTA.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.title,
    required this.body,
    required this.action,
    this.icon,
  });

  final String title;
  final String body;
  final Widget action;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final leading = icon;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null)
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.sky.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(leading, color: AppColors.sky, size: 26),
                )
              else
                const SizedBox(
                  width: 72,
                  height: 44,
                  child: CustomPaint(painter: _AscendingLinePainter()),
                ),
              const SizedBox(height: AppSpacing.md),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.title.copyWith(color: AppColors.text),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                body,
                textAlign: TextAlign.center,
                style: AppTypography.secondary.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              action,
            ],
          ),
        ),
      ),
    );
  }
}

class _AscendingLinePainter extends CustomPainter {
  const _AscendingLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = AppColors.sky
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(2, size.height * 0.82)
      ..lineTo(size.width * 0.28, size.height * 0.60)
      ..lineTo(size.width * 0.50, size.height * 0.70)
      ..lineTo(size.width * 0.72, size.height * 0.38)
      ..lineTo(size.width - 2, size.height * 0.18);
    canvas.drawPath(path, stroke);

    canvas.drawCircle(
      Offset(size.width - 2, size.height * 0.18),
      3,
      Paint()..color = AppColors.sky,
    );
  }

  @override
  bool shouldRepaint(covariant _AscendingLinePainter oldDelegate) => false;
}
