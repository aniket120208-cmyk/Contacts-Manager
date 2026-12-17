import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 8,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: palette.muted.withValues(alpha: palette.isDark ? 0.24 : 0.16),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class PulseSkeleton extends StatefulWidget {
  const PulseSkeleton({super.key, required this.child});

  final Widget child;

  @override
  State<PulseSkeleton> createState() => _PulseSkeletonState();
}

class _PulseSkeletonState extends State<PulseSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.45, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(opacity: _opacity, child: widget.child);
  }
}

class ContactSkeletonTile extends StatelessWidget {
  const ContactSkeletonTile({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          const SkeletonBox(width: 54, height: 54, radius: 18),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SkeletonBox(width: 130, height: 14),
                const SizedBox(height: 9),
                const SkeletonBox(width: 180, height: 11),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const SkeletonBox(width: 100, height: 11),
                    const Spacer(),
                    const SkeletonBox(width: 52, height: 18, radius: 10),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
