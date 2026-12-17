import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error/app_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../../core/widgets/orbit_backdrop.dart';
import '../../core/widgets/pulse_skeleton.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../../core/widgets/sync_status_pill.dart';
import '../../domain/entities/pending_mutation.dart';
import '../../domain/entities/sync_queue_item.dart';
import '../../domain/entities/sync_status.dart';
import '../providers/app_providers.dart';
import '../providers/sync_queue_provider.dart';
import '../providers/usecase_providers.dart';

class SyncCenterScreen extends ConsumerStatefulWidget {
  const SyncCenterScreen({super.key});

  @override
  ConsumerState<SyncCenterScreen> createState() => _SyncCenterScreenState();
}

class _SyncCenterScreenState extends ConsumerState<SyncCenterScreen> {
  final Set<int> _busyIds = {};
  bool _retryingAll = false;
  bool _syncingNow = false;

  void _goBack() {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/');
    }
  }

  Future<void> _retryItem(int id) async {
    if (_busyIds.contains(id)) return;
    setState(() => _busyIds.add(id));
    try {
      await ref.read(retryMutationProvider)(id);
    } on AppException catch (error) {
      if (mounted) {
        AppSnackBar.show(
          context,
          message: error.message,
          icon: Icons.error_outline_rounded,
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busyIds.remove(id));
    }
  }

  Future<void> _retryAll() async {
    if (_retryingAll) return;
    setState(() => _retryingAll = true);
    try {
      await ref.read(retryAllMutationsProvider)();
    } on AppException catch (error) {
      if (mounted) {
        AppSnackBar.show(
          context,
          message: error.message,
          icon: Icons.error_outline_rounded,
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _retryingAll = false);
    }
  }

  Future<void> _syncNow() async {
    if (_syncingNow) return;
    setState(() => _syncingNow = true);
    try {
      await ref.read(syncNowProvider)();
    } on AppException catch (error) {
      if (mounted) {
        AppSnackBar.show(
          context,
          message: error.message,
          icon: Icons.error_outline_rounded,
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _syncingNow = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final queueAsync = ref.watch(syncQueueProvider);
    final online = ref.watch(connectivityStatusProvider).asData?.value ?? true;
    final maxAttempts = ref.watch(syncConfigProvider).maxAttempts;

    return Scaffold(
      body: OrbitBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    _SyncIconButton(
                      buttonKey: const ValueKey('syncBackButton'),
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onTap: _goBack,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Sync centre',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.titleLarge,
                      ),
                    ),
                    _SyncIconButton(
                      buttonKey: const ValueKey('syncNowButton'),
                      icon: Icons.sync_rounded,
                      tooltip: 'Sync now',
                      onTap: _syncingNow ? null : _syncNow,
                      busy: _syncingNow,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: queueAsync.when(
                  loading: () => const _QueueSkeleton(),
                  error: (error, stackTrace) => Center(
                    child: SingleChildScrollView(
                      child: StateView(
                        icon: Icons.sync_problem_rounded,
                        tone: AppColors.rose,
                        title: 'Couldn\'t read the queue',
                        message: 'Something went wrong while loading pending changes.',
                        primaryLabel: 'Back to contacts',
                        primaryIcon: Icons.arrow_back_rounded,
                        onPrimary: _goBack,
                      ),
                    ),
                  ),
                  data: (queue) {
                    final failed = queue.where((item) => item.isFailed).length;
                    final pending = queue.length - failed;
                    return CustomScrollView(
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                          sliver: SliverToBoxAdapter(
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 680),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    _QueueSummaryCard(
                                      total: queue.length,
                                      pending: pending,
                                      failed: failed,
                                      online: online,
                                    ),
                                    if (!online) ...[
                                      const SizedBox(height: 12),
                                      _SyncBanner(
                                        key: const ValueKey('syncOfflineBanner'),
                                        icon: Icons.cloud_off_rounded,
                                        tone: palette.warning,
                                        background: palette.warningSoft,
                                        text:
                                            'You\'re offline. Queued changes will sync automatically when you reconnect.',
                                      ),
                                    ],
                                    if (failed > 0) ...[
                                      const SizedBox(height: 12),
                                      SizedBox(
                                        width: double.infinity,
                                        child: OutlinedButton.icon(
                                          key: const ValueKey('retryAllButton'),
                                          onPressed: _retryingAll
                                              ? null
                                              : _retryAll,
                                          icon: _retryingAll
                                              ? const SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                      ),
                                                )
                                              : const Icon(
                                                  Icons.refresh_rounded,
                                                  size: 19,
                                                ),
                                          label: Text(
                                            _retryingAll
                                                ? 'Retrying…'
                                                : 'Retry all failed',
                                          ),
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 16),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (queue.isEmpty)
                          SliverToBoxAdapter(
                            child: Center(
                              child: StateView(
                                key: const ValueKey('syncEmptyState'),
                                icon: Icons.cloud_done_rounded,
                                tone: AppColors.teal,
                                title: 'All caught up',
                                message:
                                    'Every change is safely synced. Edits you make offline will wait here until they\'re uploaded.',
                                secondaryLabel: 'Back to contacts',
                                secondaryIcon: Icons.arrow_back_rounded,
                                onSecondary: _goBack,
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
                            sliver: SliverList.builder(
                              itemCount: queue.length,
                              itemBuilder: (context, index) {
                                final item = queue[index];
                                return Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 680,
                                    ),
                                    child: StaggeredEntrance(
                                      index: index,
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 10,
                                        ),
                                        child: _QueueItemCard(
                                          key: ValueKey(
                                            'queueItem_${item.id}',
                                          ),
                                          item: item,
                                          maxAttempts: maxAttempts,
                                          busy: _busyIds.contains(item.id),
                                          onRetry: () => _retryItem(item.id),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SyncIconButton extends StatelessWidget {
  const _SyncIconButton({
    required this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.busy = false,
  });

  final Key buttonKey;
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: palette.border),
        ),
        child: InkWell(
          key: buttonKey,
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.1),
                    )
                  : Icon(icon, size: 21, color: palette.ink),
            ),
          ),
        ),
      ),
    );
  }
}

class _QueueSummaryCard extends StatelessWidget {
  const _QueueSummaryCard({
    required this.total,
    required this.pending,
    required this.failed,
    required this.online,
  });

  final int total;
  final int pending;
  final int failed;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final String title;
    final String subtitle;
    final IconData icon;
    if (total == 0) {
      title = 'Everything is in sync';
      subtitle = online
          ? 'No changes are waiting to upload.'
          : 'No changes are waiting. You\'re currently offline.';
      icon = Icons.verified_rounded;
    } else if (failed > 0) {
      title = '$failed ${failed == 1 ? 'change needs' : 'changes need'} attention';
      subtitle = pending > 0
          ? '$pending more waiting · ${online ? 'retrying automatically' : 'offline'}'
          : online
          ? 'Tap retry to send them again.'
          : 'Retrying will resume once you\'re back online.';
      icon = Icons.sync_problem_rounded;
    } else {
      title = '$pending ${pending == 1 ? 'change' : 'changes'} on the way';
      subtitle = online
          ? 'Uploading automatically. You can keep working.'
          : 'Waiting for a connection. They\'ll sync automatically.';
      icon = Icons.cloud_upload_rounded;
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: failed > 0 ? AppColors.sunsetGradient : AppColors.brandGradient,
        boxShadow: [
          BoxShadow(
            color: (failed > 0 ? AppColors.amber : AppColors.indigo)
                .withValues(alpha: 0.3),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Sora',
                        fontWeight: FontWeight.w800,
                        fontSize: 19,
                        height: 1.25,
                        letterSpacing: -0.3,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                        height: 1.4,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _StatChip(
                label: '$pending pending',
                icon: Icons.schedule_rounded,
              ),
              _StatChip(
                label: '$failed failed',
                icon: Icons.error_outline_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'PlusJakartaSans',
              fontWeight: FontWeight.w700,
              fontSize: 12,
              height: 1.1,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _SyncBanner extends StatelessWidget {
  const _SyncBanner({
    super.key,
    required this.icon,
    required this.tone,
    required this.background,
    required this.text,
  });

  final IconData icon;
  final Color tone;
  final Color background;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: tone),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: context.texts.bodySmall?.copyWith(
                color: context.palette.ink,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QueueItemCard extends StatelessWidget {
  const _QueueItemCard({
    super.key,
    required this.item,
    required this.maxAttempts,
    required this.busy,
    required this.onRetry,
  });

  final SyncQueueItem item;
  final int maxAttempts;
  final bool busy;
  final VoidCallback onRetry;

  IconData get _typeIcon {
    switch (item.type) {
      case MutationType.create:
        return Icons.person_add_alt_1_rounded;
      case MutationType.update:
        return Icons.edit_rounded;
      case MutationType.delete:
        return Icons.delete_outline_rounded;
    }
  }

  String get _typeLabel {
    switch (item.type) {
      case MutationType.create:
        return 'Create contact';
      case MutationType.update:
        return 'Update details';
      case MutationType.delete:
        return 'Delete contact';
    }
  }

  String get _actionLabel {
    switch (item.type) {
      case MutationType.create:
        return 'Creating';
      case MutationType.update:
        return 'Updating';
      case MutationType.delete:
        return 'Deleting';
    }
  }

  String _formatTime(DateTime value) {
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = context.texts;
    final mutation = item.mutation;
    final failed = item.isFailed;
    final exhausted = failed && item.attempts >= maxAttempts;
    final tone = failed ? palette.danger : palette.warning;
    final toneSoft = failed ? palette.dangerSoft : palette.warningSoft;
    final String timing;
    if (failed && exhausted) {
      timing = 'Automatic retries exhausted — retry manually.';
    } else if (failed) {
      timing =
          'Next automatic retry at ${_formatTime(mutation.nextAttemptAt)}.';
    } else {
      timing = 'Auto-retry scheduled for ${_formatTime(mutation.nextAttemptAt)}.';
    }
    final email = item.contactEmail.trim();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: failed
              ? palette.danger.withValues(alpha: 0.4)
              : palette.border.withValues(alpha: 0.9),
        ),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: toneSoft,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(_typeIcon, color: tone, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.contactName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: texts.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _typeLabel,
                      style: texts.labelMedium?.copyWith(
                        color: palette.brand,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: texts.bodySmall?.copyWith(color: palette.muted),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SyncStatusPill(
                status: failed
                    ? ContactSyncStatus.failed
                    : ContactSyncStatus.pending,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _MetaChip(
                icon: Icons.replay_rounded,
                label: item.attempts == 0
                    ? 'No failed attempts yet'
                    : 'Attempt ${item.attempts} of $maxAttempts',
              ),
              _MetaChip(icon: Icons.schedule_rounded, label: timing),
            ],
          ),
          if (mutation.lastError != null &&
              mutation.lastError!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.dangerSoft.withValues(alpha: palette.isDark ? 0.7 : 0.65),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 16, color: tone),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      mutation.lastError!,
                      style: texts.bodySmall?.copyWith(
                        color: palette.ink,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: ValueKey('retryMutation_${item.id}'),
              onPressed: busy ? null : onRetry,
              icon: busy
                  ? const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded, size: 18),
              label: Text(
                busy
                    ? '$_actionLabel…'
                    : failed
                    ? 'Retry now'
                    : 'Sync now',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: palette.surfaceMuted.withValues(alpha: palette.isDark ? 0.7 : 0.85),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: palette.muted),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              style: context.texts.bodySmall?.copyWith(
                color: palette.muted,
                height: 1.25,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QueueSkeleton extends StatelessWidget {
  const _QueueSkeleton();

  @override
  Widget build(BuildContext context) {
    return PulseSkeleton(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: const [
          SkeletonBox(height: 150, radius: 26),
          SizedBox(height: 16),
          SkeletonBox(height: 170, radius: 22),
          SizedBox(height: 10),
          SkeletonBox(height: 170, radius: 22),
        ],
      ),
    );
  }
}
