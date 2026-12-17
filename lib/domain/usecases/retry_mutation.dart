import '../repositories/sync_repository.dart';

class RetryMutation {
  const RetryMutation(this._repository);

  final SyncRepository _repository;

  Future<void> call(int mutationId) => _repository.retryMutation(mutationId);
}
