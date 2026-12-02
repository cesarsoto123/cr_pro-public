import 'package:flutter/material.dart';

import '../../../../app/design/app_colors.dart';

/// Minimal line chart for the Progreso exercise detail. No chart dependency.
class ProgressChart extends StatelessWidget {
  const ProgressChart({
    super.key,
    required this.values,
    required this.color,
    this.height = 160,
  });

  final List<double> values;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      key: const Key('progress_chart'),
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _ProgressChartPainter(values, color)),
    );
  }
}

class _ProgressChartPainter extends CustomPainter {
  _ProgressChartPainter(this.values, this.color);

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) {
      return;
    }

    final grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      final y = 8 + (size.height - 16) * i / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    var min = values.first;
    var max = values.first;
    for (final value in values) {
      if (value < min) min = value;
      if (value > max) max = value;
    }
    final span = (max - min).abs() < 0.0001 ? 1.0 : max - min;

    Offset pointAt(int index) {
      final x = values.length == 1
          ? size.width / 2
          : 6 + (size.width - 12) * index / (values.length - 1);
      final y = 8 + (size.height - 16) * (1 - (values[index] - min) / span);
      return Offset(x, y);
    }

    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final point = pointAt(i);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (var i = 0; i < values.length; i++) {
      final point = pointAt(i);
      final isLast = i == values.length - 1;
      canvas.drawCircle(
        point,
        isLast ? 4 : 2.5,
        Paint()..color = isLast ? AppColors.record : color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ProgressChartPainter oldDelegate) {
    if (oldDelegate.color != color ||
        oldDelegate.values.length != values.length) {
      return true;
    }
    for (var i = 0; i < values.length; i++) {
      if (oldDelegate.values[i] != values[i]) {
        return true;
      }
    }
    return false;
  }
}
