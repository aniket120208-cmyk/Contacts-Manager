import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../providers/app_providers.dart';
import '../providers/sync_queue_provider.dart';

class SyncBadge extends ConsumerWidget {
  const SyncBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final queue = ref.watch(syncQueueProvider).asData?.value ?? const [];
    final online = ref.watch(connectivityStatusProvider).asData?.value ?? true;
    final failed = queue.where((item) => item.isFailed).length;
    final pending = queue.length - failed;

    final String label;
    final IconData icon;
    final Color foreground;
    final Color background;
    if (failed > 0) {
      label = '$failed failed';
      icon = Icons.sync_problem_rounded;
      foreground = palette.danger;
      background = palette.dangerSoft;
    } else if (pending > 0) {
      label = '$pending pending';
      icon = Icons.cloud_upload_rounded;
      foreground = palette.warning;
      background = palette.warningSoft;
    } else if (!online) {
      label = 'Offline';
      icon = Icons.cloud_off_rounded;
      foreground = palette.muted;
      background = palette.surfaceMuted;
    } else {
      label = 'Synced';
      icon = Icons.cloud_done_rounded;
      foreground = palette.success;
      background = palette.successSoft;
    }

    return Semantics(
      button: true,
      label: 'Sync centre, $label',
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          key: const ValueKey('syncBadge'),
          borderRadius: BorderRadius.circular(999),
          onTap: () => context.push('/sync'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: foreground),
                const SizedBox(width: 6),
                Flexible(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Text(
                      label,
                      key: ValueKey(label),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        height: 1.1,
                        color: foreground,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
