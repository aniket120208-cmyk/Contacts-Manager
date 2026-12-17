import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../providers/theme_mode_controller.dart';

class ThemeModeButton extends ConsumerWidget {
  const ThemeModeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: isDark ? 'Switch to light theme' : 'Switch to dark theme',
      child: Tooltip(
        message: isDark ? 'Light theme' : 'Dark theme',
        child: Material(
          color: palette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: palette.border),
          ),
          child: InkWell(
            key: const ValueKey('themeToggleButton'),
            borderRadius: BorderRadius.circular(14),
            onTap: () => ref
                .read(themeModeProvider.notifier)
                .toggle(Theme.of(context).brightness),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  transitionBuilder: (child, animation) => RotationTransition(
                    turns: Tween<double>(begin: 0.85, end: 1).animate(animation),
                    child: FadeTransition(opacity: animation, child: child),
                  ),
                  child: Icon(
                    isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                    key: ValueKey(isDark),
                    size: 21,
                    color: isDark
                        ? const Color(0xFFFBBF24)
                        : palette.brand,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
