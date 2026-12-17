import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_keys.dart';
import '../../data/sync/sync_event.dart';
import '../providers/app_providers.dart';

class SyncEventScope extends ConsumerStatefulWidget {
  const SyncEventScope({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SyncEventScope> createState() => _SyncEventScopeState();
}

class _SyncEventScopeState extends ConsumerState<SyncEventScope> {
  int _lastEventId = -1;

  void _handle(SyncItemFailed event) {
    final id = event.mutation.id;
    if (id == _lastEventId) return;
    _lastEventId = id;
    final messenger = rootScaffoldMessengerKey.currentState;
    if (messenger == null) return;
    final name = event.contactName;
    final message = event.exhausted
        ? '$name couldn\'t be synced after several attempts.'
        : '$name failed to sync. We\'ll retry automatically.';
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          content: Row(
            children: [
              const Icon(
                Icons.sync_problem_rounded,
                size: 20,
                color: Color(0xFFFDA4AF),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(message, maxLines: 3, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          action: SnackBarAction(
            label: 'Review',
            onPressed: () {
              final context = rootNavigatorKey.currentContext;
              if (context == null) return;
              final router = GoRouter.maybeOf(context);
              final location = router?.routerDelegate.currentConfiguration.uri.path;
              if (location != '/sync') {
                router?.push('/sync');
              }
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<SyncEvent>>(syncEventsProvider, (previous, next) {
      final event = next.asData?.value;
      if (event is SyncItemFailed) _handle(event);
    });
    return widget.child;
  }
}
