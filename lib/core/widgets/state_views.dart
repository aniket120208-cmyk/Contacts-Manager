import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class StateIllustration extends StatelessWidget {
  const StateIllustration({
    super.key,
    required this.icon,
    required this.tone,
    this.size = 124,
  });

  final IconData icon;
  final Color tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.9, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      builder: (context, value, child) =>
          Transform.scale(scale: value, child: child),
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    tone.withValues(alpha: palette.isDark ? 0.2 : 0.13),
                    tone.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
            Transform.rotate(
              angle: -0.35,
              child: Container(
                width: size * 0.78,
                height: size * 0.42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: tone.withValues(alpha: 0.28),
                    width: 1.6,
                  ),
                ),
              ),
            ),
            Container(
              width: size * 0.64,
              height: size * 0.64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: tone.withValues(alpha: 0.18),
                  width: 1.4,
                ),
              ),
            ),
            Container(
              width: size * 0.48,
              height: size * 0.48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [tone.withValues(alpha: 0.95), tone],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: tone.withValues(alpha: 0.32),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: size * 0.22),
            ),
            Positioned(
              top: size * 0.14,
              right: size * 0.13,
              child: Container(
                width: size * 0.085,
                height: size * 0.085,
                decoration: const BoxDecoration(
                  color: Color(0xFF5EEAD4),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              bottom: size * 0.18,
              left: size * 0.09,
              child: Container(
                width: size * 0.06,
                height: size * 0.06,
                decoration: const BoxDecoration(
                  color: Color(0xFFFCD34D),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StateView extends StatelessWidget {
  const StateView({
    super.key,
    required this.icon,
    required this.tone,
    required this.title,
    required this.message,
    this.primaryLabel,
    this.primaryIcon,
    this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.secondaryIcon,
  });

  final IconData icon;
  final Color tone;
  final String title;
  final String message;
  final String? primaryLabel;
  final IconData? primaryIcon;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final IconData? secondaryIcon;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = context.texts;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 18, 28, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          StateIllustration(icon: icon, tone: tone),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: texts.headlineSmall?.copyWith(color: palette.ink),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: texts.bodyMedium?.copyWith(color: palette.muted),
            ),
          ),
          if (primaryLabel != null && onPrimary != null) ...[
            const SizedBox(height: 22),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: FilledButton.icon(
                onPressed: onPrimary,
                icon: Icon(primaryIcon ?? Icons.refresh_rounded, size: 20),
                label: Text(primaryLabel!),
              ),
            ),
          ],
          if (secondaryLabel != null && onSecondary != null) ...[
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: onSecondary,
              icon: Icon(secondaryIcon ?? Icons.arrow_back_rounded, size: 18),
              label: Text(secondaryLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
