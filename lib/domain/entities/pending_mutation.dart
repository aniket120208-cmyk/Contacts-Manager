import 'package:freezed_annotation/freezed_annotation.dart';

import 'contact_draft.dart';

part 'pending_mutation.freezed.dart';

enum MutationType { create, update, delete }

enum MutationStatus { pending, failed }

@freezed
abstract class PendingMutation with _$PendingMutation {
  const PendingMutation._();

  const factory PendingMutation({
    required int id,
    required String contactId,
    required MutationType type,
    ContactDraft? payload,
    @Default(0) int attempts,
    @Default(MutationStatus.pending) MutationStatus status,
    required DateTime nextAttemptAt,
    String? lastError,
    @Default(0) int revision,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _PendingMutation;

  bool get isFailed => status == MutationStatus.failed;
}
