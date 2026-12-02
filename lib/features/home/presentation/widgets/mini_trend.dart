import 'package:flutter/material.dart';

import '../../../../app/design/app_colors.dart';
import '../../domain/home_insights.dart';

/// Tiny six-week improvements sparkline.
///
/// The current week is drawn as a hollow point, so it reads as "in progress"
/// instead of a finished value. Empty and single-point lists are valid.
class MiniTrend extends StatelessWidget {
  const MiniTrend({super.key, required this.points, this.height = 18});

  final List<WeekPoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final summary = points.isEmpty
        ? 'Sin datos de tendencia'
        : 'Mejoras por semana: '
              '${points.map((point) => point.improvementsCount).join(', ')}';

    return Semantics(
      image: true,
      label: summary,
      child: ExcludeSemantics(
        child: SizedBox(
          width: 64,
          height: height,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) {
              return CustomPaint(
                painter: _MiniTrendPainter(points: points, progress: progress),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MiniTrendPainter extends CustomPainter {
  const _MiniTrendPainter({required this.points, required this.progress});

  final List<WeekPoint> points;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.width <= 0 || size.height <= 0) {
      return;
    }

    final maxCount = points.fold<int>(
      0,
      (current, point) =>
          point.improvementsCount > current ? point.improvementsCount : current,
    );
    const left = 2.0;
    final right = size.width - 2;
    const top = 2.5;
    final bottom = size.height - 2.5;
    final opacity = progress.clamp(0.0, 1.0);

    Offset pointAt(int index) {
      if (points.length == 1) {
        return Offset(size.width / 2, size.height / 2);
      }

      final x = left + (right - left) * index / (points.length - 1);
      final ratio = maxCount == 0
          ? 0.0
          : points[index].improvementsCount / maxCount;
      return Offset(x, bottom - (bottom - top) * ratio);
    }

    final linePaint = Paint()
      ..color = AppColors.sky.withValues(alpha: 0.85 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (points.length > 1) {
      final path = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
      for (var index = 1; index < points.length; index++) {
        final point = pointAt(index);
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, linePaint);
    }

    final dotPaint = Paint()
      ..color = AppColors.sky.withValues(alpha: 0.9 * opacity);
    final hollowFill = Paint()
      ..color = AppColors.surface.withValues(alpha: opacity);

    for (var index = 0; index < points.length; index++) {
      final point = pointAt(index);
      if (points[index].isCurrent) {
        canvas.drawCircle(point, 2.8, hollowFill);
        canvas.drawCircle(point, 2.8, linePaint);
      } else {
        canvas.drawCircle(point, 1.8, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MiniTrendPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.progress != progress;
  }
}
