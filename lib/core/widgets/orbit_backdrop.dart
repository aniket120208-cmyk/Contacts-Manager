import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class OrbitBackdrop extends StatelessWidget {
  const OrbitBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _AuroraPainter(isDark: palette.isDark)),
          ),
        ),
        child,
      ],
    );
  }
}

class _AuroraPainter extends CustomPainter {
  const _AuroraPainter({required this.isDark});

  final bool isDark;

  void _blob(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double alpha,
  ) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: alpha),
          color.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final strength = isDark ? 1.35 : 1.0;
    _blob(
      canvas,
      Offset(size.width * 0.92, size.height * 0.04),
      size.width * 0.72,
      const Color(0xFF6D5DF6),
      0.16 * strength,
    );
    _blob(
      canvas,
      Offset(size.width * 0.05, size.height * 0.42),
      size.width * 0.6,
      const Color(0xFF14B8A6),
      0.09 * strength,
    );
    _blob(
      canvas,
      Offset(size.width * 0.82, size.height * 0.88),
      size.width * 0.66,
      const Color(0xFFEC4899),
      0.065 * strength,
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) {
    return oldDelegate.isDark != isDark;
  }
}
