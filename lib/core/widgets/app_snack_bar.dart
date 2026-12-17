import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

abstract final class AppSnackBar {
  static void show(
    BuildContext context, {
    required String message,
    IconData icon = Icons.info_outline_rounded,
    bool isError = false,
    bool isSuccess = false,
    SnackBarAction? action,
    Duration duration = const Duration(seconds: 3),
  }) {
    final palette = context.palette;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    final Color iconColor;
    if (isError) {
      iconColor = palette.isDark
          ? const Color(0xFFBE123C)
          : const Color(0xFFFDA4AF);
    } else if (isSuccess) {
      iconColor = palette.isDark
          ? const Color(0xFF047857)
          : const Color(0xFF5EEAD4);
    } else {
      iconColor = palette.isDark
          ? const Color(0xFF4F46E5)
          : const Color(0xFFA5B4FC);
    }
    messenger.showSnackBar(
      SnackBar(
        duration: duration,
        action: action,
        content: Row(
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, maxLines: 3, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}
