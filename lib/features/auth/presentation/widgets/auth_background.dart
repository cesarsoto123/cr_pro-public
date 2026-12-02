import 'package:flutter/material.dart';

import '../../../../app/design/app_colors.dart';

/// Slow aurora backdrop for the auth and splash surfaces.
///
/// The drift is a single 20 s pass, not a loop: it settles instead of keeping
/// the rasterizer busy forever. When the platform asks for reduced motion the
/// backdrop renders the settled frame immediately.
class AuthBackground extends StatefulWidget {
  const AuthBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AuthBackground> createState() => _AuthBackgroundState();
}

class _AuthBackgroundState extends State<AuthBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  );

  bool? _reduceMotion;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduceMotion) {
      return;
    }
    _reduceMotion = reduceMotion;

    if (reduceMotion) {
      _controller.stop();
      _controller.value = 0.45;
    } else if (!_controller.isAnimating) {
      _controller.forward(from: _controller.value);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      key: const Key('auth_background'),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return CustomPaint(
            painter: _AuroraPainter(_controller.value),
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  const _AuroraPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = AppColors.bg);

    final drift = Curves.easeInOut.transform(progress.clamp(0.0, 1.0));
    final shortest = size.shortestSide;

    _glow(
      canvas,
      size,
      center: Offset(
        size.width * (0.16 + 0.10 * drift),
        size.height * (0.10 + 0.05 * drift),
      ),
      radius: shortest * 0.95,
      color: AppColors.sky,
      alpha: 0.26,
    );

    _glow(
      canvas,
      size,
      center: Offset(
        size.width * (0.86 - 0.07 * drift),
        size.height * (0.82 - 0.08 * drift),
      ),
      radius: shortest * 1.05,
      color: AppColors.violet,
      alpha: 0.22,
    );

    _glow(
      canvas,
      size,
      center: Offset(
        size.width * (0.62 + 0.05 * drift),
        size.height * (0.30 + 0.04 * drift),
      ),
      radius: shortest * 0.55,
      color: AppColors.sky,
      alpha: 0.08,
    );
  }

  void _glow(
    Canvas canvas,
    Size size, {
    required Offset center,
    required double radius,
    required Color color,
    required double alpha,
  }) {
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: alpha),
          color.withValues(alpha: 0),
        ],
      ).createShader(bounds);
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
