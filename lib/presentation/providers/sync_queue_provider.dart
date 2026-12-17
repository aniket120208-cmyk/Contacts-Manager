import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/sync_queue_item.dart';
import 'usecase_providers.dart';

final syncQueueProvider = StreamProvider.autoDispose<List<SyncQueueItem>>((ref) {
  return ref.watch(watchSyncQueueProvider)();
});
