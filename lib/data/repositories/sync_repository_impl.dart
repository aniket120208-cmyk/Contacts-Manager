import 'dart:convert';

import '../../domain/entities/contact_draft.dart';
import '../../domain/entities/pending_mutation.dart';
import '../../domain/entities/sync_queue_item.dart';
import '../../domain/repositories/sync_repository.dart';
import '../local/app_database.dart';
import '../local/contact_dao.dart';
import '../sync/sync_engine.dart';

class SyncRepositoryImpl implements SyncRepository {
  SyncRepositoryImpl({
    required this._dao,
    required this._engine,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ContactDao _dao;
  final SyncEngine _engine;
  final DateTime Function() _clock;

  @override
  Stream<List<SyncQueueItem>> watchQueue() {
    return _dao.watchQueueEntries().map(
      (entries) => entries.map(_toQueueItem).toList(),
    );
  }

  @override
  Future<void> retryMutation(int mutationId) async {
    await _dao.resetMutationForRetry(mutationId, _clock());
    await _engine.flush(ignoreSchedule: true);
  }

  @override
  Future<void> retryAllFailed() async {
    await _dao.resetAllFailed(_clock());
    await _engine.flush(ignoreSchedule: true);
  }

  @override
  Future<void> flush() => _engine.flush(ignoreSchedule: true);

  SyncQueueItem _toQueueItem(QueueEntry entry) {
    final row = entry.mutation;
    final contact = entry.contact;
    final name = contact == null
        ? 'Unknown contact'
        : '${contact.firstName} ${contact.lastName}'.trim();
    return SyncQueueItem(
      mutation: _mutationFromRow(row),
      contactName: name.isEmpty ? 'Unnamed contact' : name,
      contactEmail: contact?.email ?? '',
      imageUrl: contact?.imageUrl,
    );
  }

  PendingMutation _mutationFromRow(PendingMutationRow row) {
    ContactDraft? payload;
    final rawPayload = row.payload;
    if (rawPayload != null) {
      try {
        final decoded = jsonDecode(rawPayload);
        if (decoded is Map<String, dynamic>) {
          payload = ContactDraft.fromJson(decoded);
        }
      } catch (_) {
        payload = null;
      }
    }
    return PendingMutation(
      id: row.id,
      contactId: row.contactId,
      type: row.type,
      payload: payload,
      attempts: row.attempts,
      status: row.status,
      nextAttemptAt: row.nextAttemptAt,
      lastError: row.lastError,
      revision: row.revision,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
