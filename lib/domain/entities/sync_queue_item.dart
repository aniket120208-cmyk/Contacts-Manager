import 'package:freezed_annotation/freezed_annotation.dart';

import 'pending_mutation.dart';

part 'sync_queue_item.freezed.dart';

@freezed
abstract class SyncQueueItem with _$SyncQueueItem {
  const SyncQueueItem._();

  const factory SyncQueueItem({
    required PendingMutation mutation,
    @Default('Unknown contact') String contactName,
    @Default('') String contactEmail,
    String? imageUrl,
  }) = _SyncQueueItem;

  bool get isFailed => mutation.isFailed;
  bool get isPending => !mutation.isFailed;
  int get attempts => mutation.attempts;
  MutationType get type => mutation.type;
  String get contactId => mutation.contactId;
  int get id => mutation.id;
}
