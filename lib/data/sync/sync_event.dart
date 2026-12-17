import '../../core/error/app_exception.dart';
import '../../domain/entities/pending_mutation.dart';

sealed class SyncEvent {
  const SyncEvent();
}

final class SyncItemFailed extends SyncEvent {
  const SyncItemFailed({
    required this.mutation,
    required this.contactName,
    required this.error,
    required this.exhausted,
  });

  final PendingMutation mutation;
  final String contactName;
  final AppException error;
  final bool exhausted;
}
