import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class OrbitLogoMark extends StatelessWidget {
  const OrbitLogoMark({
    super.key,
    this.size = 44,
    this.showBackground = true,
    this.radiusFactor = 0.3,
  });

  final double size;
  final bool showBackground;
  final double radiusFactor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: OrbitLogoPainter(
          showBackground: showBackground,
          radiusFactor: radiusFactor,
        ),
      ),
    );
  }
}

class OrbitLogoPainter extends CustomPainter {
  const OrbitLogoPainter({
    this.showBackground = true,
    this.radiusFactor = 0.3,
  });

  final bool showBackground;
  final double radiusFactor;

  Offset _pointOnRing(
    Offset center,
    double width,
    double height,
    double angle,
    double rotation,
  ) {
    final x = (width / 2) * math.cos(angle);
    final y = (height / 2) * math.sin(angle);
    return Offset(
      center.dx + x * math.cos(rotation) - y * math.sin(rotation),
      center.dy + x * math.sin(rotation) + y * math.cos(rotation),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Offset.zero & size;
    if (showBackground) {
      final rrect = RRect.fromRectAndRadius(
        rect,
        Radius.circular(s * radiusFactor),
      );
      final backgroundPaint = Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF7869FF), Color(0xFF5046E5), Color(0xFF4338CA)],
          stops: [0, 0.55, 1],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect);
      canvas.drawRRect(rrect, backgroundPaint);
      canvas.save();
      canvas.clipRRect(rrect);
      canvas.drawCircle(
        Offset(s * 0.16, s * 0.1),
        s * 0.42,
        Paint()..color = Colors.white.withValues(alpha: 0.12),
      );
      canvas.drawCircle(
        Offset(s * 0.94, s * 0.98),
        s * 0.4,
        Paint()..color = const Color(0xFF22D3EE).withValues(alpha: 0.28),
      );
      canvas.restore();
    }

    final center = Offset(s * 0.5, s * 0.51);
    final ringOneWidth = s * 0.74;
    final ringOneHeight = s * 0.29;
    const ringOneRotation = -0.5;
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.036
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.94);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(ringOneRotation);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: ringOneWidth,
        height: ringOneHeight,
      ),
      ringPaint,
    );
    canvas.restore();

    final ringTwoPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.026
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.55);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(0.62);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: s * 0.64,
        height: s * 0.23,
      ),
      ringTwoPaint,
    );
    canvas.restore();

    final tealDot = _pointOnRing(
      center,
      ringOneWidth,
      ringOneHeight,
      3.65,
      ringOneRotation,
    );
    canvas.drawCircle(
      tealDot,
      s * 0.052,
      Paint()..color = const Color(0xFF5EEAD4),
    );
    canvas.drawCircle(
      tealDot,
      s * 0.052,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.014
        ..color = Colors.white.withValues(alpha: 0.9),
    );

    final amberDot = _pointOnRing(
      center,
      s * 0.64,
      s * 0.23,
      0.6,
      0.62,
    );
    canvas.drawCircle(
      amberDot,
      s * 0.04,
      Paint()..color = const Color(0xFFFCD34D),
    );
    canvas.drawCircle(
      amberDot,
      s * 0.04,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.012
        ..color = Colors.white.withValues(alpha: 0.85),
    );

    final badgeRadius = s * 0.185;
    canvas.drawCircle(
      center.translate(0, s * 0.016),
      badgeRadius,
      Paint()
        ..color = const Color(0x400B1020)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.035),
    );
    canvas.drawCircle(center, badgeRadius, Paint()..color = Colors.white);

    final personPaint = Paint()..color = const Color(0xFF4338CA);
    canvas.drawCircle(
      center.translate(0, -s * 0.036),
      s * 0.058,
      personPaint,
    );
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: badgeRadius)),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, s * 0.135),
        width: s * 0.25,
        height: s * 0.18,
      ),
      personPaint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant OrbitLogoPainter oldDelegate) {
    return oldDelegate.showBackground != showBackground ||
        oldDelegate.radiusFactor != radiusFactor;
  }
}

class OrbitWordmark extends StatelessWidget {
  const OrbitWordmark({super.key, this.markSize = 40, this.showTagline = true});

  final double markSize;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        OrbitLogoMark(size: markSize),
        SizedBox(width: markSize * 0.24),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Orbit',
              style: TextStyle(
                fontFamily: 'Sora',
                fontWeight: FontWeight.w800,
                fontSize: markSize * 0.5,
                height: 1.05,
                letterSpacing: -0.6,
                color: palette.ink,
              ),
            ),
            if (showTagline)
              Text(
                'CONTACTS',
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontWeight: FontWeight.w800,
                  fontSize: markSize * 0.215,
                  letterSpacing: 2.1,
                  height: 1.35,
                  color: palette.brand,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
