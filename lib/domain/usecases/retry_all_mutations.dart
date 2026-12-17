import '../repositories/sync_repository.dart';

class RetryAllMutations {
  const RetryAllMutations(this._repository);

  final SyncRepository _repository;

  Future<void> call() => _repository.retryAllFailed();
}
