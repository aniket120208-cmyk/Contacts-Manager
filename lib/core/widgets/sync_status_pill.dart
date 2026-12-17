import 'package:flutter/material.dart';

import '../../domain/entities/sync_status.dart';
import '../theme/app_theme.dart';

class SyncStatusPill extends StatelessWidget {
  const SyncStatusPill({
    super.key,
    required this.status,
    this.dense = false,
    this.onDark = false,
  });

  final ContactSyncStatus status;
  final bool dense;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final String label;
    final IconData icon;
    final Color color;
    final Color background;
    switch (status) {
      case ContactSyncStatus.synced:
        label = 'Synced';
        icon = Icons.check_circle_rounded;
        color = onDark ? Colors.white : palette.success;
        background = onDark
            ? Colors.white.withValues(alpha: 0.2)
            : palette.successSoft;
      case ContactSyncStatus.pending:
        label = 'Pending';
        icon = Icons.cloud_upload_rounded;
        color = onDark ? Colors.white : palette.warning;
        background = onDark
            ? Colors.white.withValues(alpha: 0.2)
            : palette.warningSoft;
      case ContactSyncStatus.failed:
        label = 'Failed';
        icon = Icons.error_rounded;
        color = onDark ? Colors.white : palette.danger;
        background = onDark
            ? Colors.white.withValues(alpha: 0.2)
            : palette.dangerSoft;
    }
    return Semantics(
      label: 'Sync status: $label',
      child: Container(
        padding: dense
            ? const EdgeInsets.symmetric(horizontal: 7, vertical: 3)
            : const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: dense ? 11 : 15, color: color),
            SizedBox(width: dense ? 4 : 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontWeight: FontWeight.w700,
                fontSize: dense ? 10 : 12.5,
                height: 1.1,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
