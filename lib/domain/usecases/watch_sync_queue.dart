import '../entities/sync_queue_item.dart';
import '../repositories/sync_repository.dart';

class WatchSyncQueue {
  const WatchSyncQueue(this._repository);

  final SyncRepository _repository;

  Stream<List<SyncQueueItem>> call() => _repository.watchQueue();
}
