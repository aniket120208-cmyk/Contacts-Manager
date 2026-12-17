import '../entities/sync_queue_item.dart';

abstract interface class SyncRepository {
  Stream<List<SyncQueueItem>> watchQueue();

  Future<void> retryMutation(int mutationId);

  Future<void> retryAllFailed();

  Future<void> flush();
}
