import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/entities/contact_draft.dart';
import '../../domain/entities/contact_sort.dart';
import '../../domain/entities/pending_mutation.dart';
import '../../domain/entities/sync_status.dart';
import 'app_database.dart';

part 'contact_dao.g.dart';

class QueueEntry {
  const QueueEntry({required this.mutation, required this.contact});

  final PendingMutationRow mutation;
  final ContactRow? contact;
}

@DriftAccessor(tables: [Contacts, PendingMutations])
class ContactDao extends DatabaseAccessor<AppDatabase> with _$ContactDaoMixin {
  ContactDao(super.attachedDatabase);

  SimpleSelectStatement<$ContactsTable, ContactRow> _visibleRowsQuery({
    required String query,
    required ContactSort sort,
    required int limit,
  }) {
    final statement = select(contacts)
      ..where((t) => t.isDeleted.equals(false));
    final tokens = query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .toList();
    if (tokens.isNotEmpty) {
      statement.where((t) {
        Expression<bool>? combined;
        for (final token in tokens) {
          final clause =
              t.firstName.lower().contains(token) |
              t.lastName.lower().contains(token) |
              t.email.lower().contains(token);
          combined = combined == null ? clause : combined & clause;
        }
        return combined!;
      });
    }
    if (sort == ContactSort.name) {
      statement.orderBy([
        (t) => OrderingTerm(expression: t.firstName.lower()),
        (t) => OrderingTerm(expression: t.lastName.lower()),
        (t) => OrderingTerm(expression: t.id),
      ]);
    } else {
      statement.orderBy([
        (t) => OrderingTerm(
          expression: const CustomExpression<int>(
            "CASE WHEN city IS NULL OR TRIM(city) = '' THEN 1 ELSE 0 END",
          ),
        ),
        (t) => OrderingTerm(expression: t.city.lower()),
        (t) => OrderingTerm(expression: t.firstName.lower()),
        (t) => OrderingTerm(expression: t.lastName.lower()),
      ]);
    }
    statement.limit(limit);
    return statement;
  }

  Stream<List<ContactRow>> watchVisibleRows({
    required String query,
    required ContactSort sort,
    required int limit,
  }) {
    return _visibleRowsQuery(query: query, sort: sort, limit: limit).watch();
  }

  Future<List<ContactRow>> getVisibleRows({
    required String query,
    required ContactSort sort,
    required int limit,
  }) {
    return _visibleRowsQuery(query: query, sort: sort, limit: limit).get();
  }

  Stream<ContactRow?> watchContactRow(String id) {
    return (select(contacts)
          ..where((t) => t.id.equals(id) & t.isDeleted.equals(false)))
        .watchSingleOrNull();
  }

  Future<ContactRow?> getContactRow(String id) {
    return (select(contacts)
          ..where((t) => t.id.equals(id) & t.isDeleted.equals(false)))
        .getSingleOrNull();
  }

  Future<ContactRow?> getContactRowAny(String id) {
    return (select(contacts)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> upsertRemoteContacts(List<ContactRow> incoming) async {
    if (incoming.isEmpty) return;
    await transaction(() async {
      final ids = incoming.map((row) => row.id).toSet().toList();
      final existingRows = await (select(
        contacts,
      )..where((t) => t.id.isIn(ids))).get();
      final existingById = {for (final row in existingRows) row.id: row};
      for (final row in incoming) {
        final existing = existingById[row.id];
        if (existing != null &&
            (existing.isDeleted ||
                existing.syncStatus != ContactSyncStatus.synced)) {
          continue;
        }
        final merged = existing == null
            ? row
            : row.copyWith(createdAt: existing.createdAt);
        await into(contacts).insertOnConflictUpdate(merged);
      }
    });
  }

  Future<void> insertNewContact(
    ContactRow contact,
    ContactDraft draft,
    DateTime now,
  ) async {
    await transaction(() async {
      await into(contacts).insert(contact);
      await into(pendingMutations).insert(
        PendingMutationsCompanion.insert(
          contactId: contact.id,
          type: MutationType.create,
          payload: Value(jsonEncode(draft.toJson())),
          status: MutationStatus.pending,
          nextAttemptAt: now,
          revision: const Value(0),
          createdAt: now,
          updatedAt: now,
        ),
      );
    });
  }

  Future<void> updateContactWithMutation(
    ContactRow updated,
    ContactDraft draft,
    DateTime now,
  ) async {
    await transaction(() async {
      final existing = await getMutationForContact(updated.id);
      final payload = jsonEncode(draft.toJson());
      if (existing == null) {
        await into(pendingMutations).insert(
          PendingMutationsCompanion.insert(
            contactId: updated.id,
            type: MutationType.update,
            payload: Value(payload),
            status: MutationStatus.pending,
            nextAttemptAt: now,
            revision: const Value(0),
            createdAt: now,
            updatedAt: now,
          ),
        );
      } else {
        await (update(pendingMutations)
              ..where((t) => t.id.equals(existing.id)))
            .write(
              PendingMutationsCompanion(
                payload: Value(payload),
                attempts: const Value(0),
                status: const Value(MutationStatus.pending),
                nextAttemptAt: Value(now),
                lastError: const Value(null),
                revision: Value(existing.revision + 1),
                updatedAt: Value(now),
              ),
            );
      }
      await (update(contacts)..where((t) => t.id.equals(updated.id))).write(
        ContactsCompanion(
          remoteId: Value(updated.remoteId),
          firstName: Value(updated.firstName),
          lastName: Value(updated.lastName),
          email: Value(updated.email),
          phone: Value(updated.phone),
          company: Value(updated.company),
          jobTitle: Value(updated.jobTitle),
          department: Value(updated.department),
          addressLine: Value(updated.addressLine),
          city: Value(updated.city),
          state: Value(updated.state),
          postalCode: Value(updated.postalCode),
          country: Value(updated.country),
          syncStatus: Value(updated.syncStatus),
          updatedAt: Value(updated.updatedAt),
        ),
      );
    });
  }

  Future<void> deleteContactOptimistic({
    required ContactRow existing,
    required DateTime now,
  }) async {
    await transaction(() async {
      final mutation = await getMutationForContact(existing.id);
      if (existing.remoteId == null) {
        if (mutation != null) {
          await (delete(pendingMutations)..where((t) => t.id.equals(mutation.id))).go();
        }
        await (delete(contacts)..where((t) => t.id.equals(existing.id))).go();
        return;
      }
      if (mutation == null) {
        await into(pendingMutations).insert(
          PendingMutationsCompanion.insert(
            contactId: existing.id,
            type: MutationType.delete,
            status: MutationStatus.pending,
            nextAttemptAt: now,
            revision: const Value(0),
            createdAt: now,
            updatedAt: now,
          ),
        );
      } else if (mutation.type != MutationType.delete) {
        await (update(pendingMutations)
              ..where((t) => t.id.equals(mutation.id)))
            .write(
              PendingMutationsCompanion(
                type: const Value(MutationType.delete),
                payload: const Value(null),
                attempts: const Value(0),
                status: const Value(MutationStatus.pending),
                nextAttemptAt: Value(now),
                lastError: const Value(null),
                revision: Value(mutation.revision + 1),
                updatedAt: Value(now),
              ),
            );
      }
      await (update(contacts)..where((t) => t.id.equals(existing.id))).write(
        ContactsCompanion(
          isDeleted: const Value(true),
          syncStatus: const Value(ContactSyncStatus.pending),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<PendingMutationRow?> getMutationForContact(String contactId) {
    return (select(pendingMutations)
          ..where((t) => t.contactId.equals(contactId)))
        .getSingleOrNull();
  }

  Future<PendingMutationRow?> getMutationRow(int id) {
    return (select(
      pendingMutations,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> deleteMutation(int id) async {
    await (delete(pendingMutations)..where((t) => t.id.equals(id))).go();
  }

  Future<List<PendingMutationRow>> getDueMutations({
    required DateTime now,
    required int maxAttempts,
    required bool includeScheduledPending,
  }) {
    return (select(pendingMutations)
          ..where((t) {
            final underLimit = t.attempts.isSmallerThanValue(maxAttempts);
            final scheduled = includeScheduledPending
                ? (t.nextAttemptAt.isSmallerOrEqualValue(now) |
                      t.status.equalsValue(MutationStatus.pending))
                : t.nextAttemptAt.isSmallerOrEqualValue(now);
            return underLimit & scheduled;
          })
          ..orderBy([(t) => OrderingTerm(expression: t.id)]))
        .get();
  }

  Future<DateTime?> getNextRetryAt({required int maxAttempts}) async {
    final rows = await (select(
      pendingMutations,
    )..where((t) => t.attempts.isSmallerThanValue(maxAttempts))).get();
    if (rows.isEmpty) return null;
    DateTime? earliest;
    for (final row in rows) {
      if (earliest == null || row.nextAttemptAt.isBefore(earliest)) {
        earliest = row.nextAttemptAt;
      }
    }
    return earliest;
  }

  Future<bool> completeMutation({
    required PendingMutationRow mutation,
    required DateTime now,
  }) {
    return transaction(() async {
      final current = await getMutationRow(mutation.id);
      if (current == null) return false;
      if (current.revision != mutation.revision) return false;
      await (delete(pendingMutations)..where((t) => t.id.equals(mutation.id))).go();
      await (update(contacts)..where((t) => t.id.equals(mutation.contactId))).write(
        ContactsCompanion(
          syncStatus: const Value(ContactSyncStatus.synced),
          updatedAt: Value(now),
        ),
      );
      return true;
    });
  }

  Future<bool> recordMutationFailure({
    required PendingMutationRow mutation,
    required int attempts,
    required MutationStatus status,
    required DateTime nextAttemptAt,
    required String? error,
    required DateTime now,
  }) {
    return transaction(() async {
      final current = await getMutationRow(mutation.id);
      if (current == null) return false;
      if (current.revision != mutation.revision) return false;
      await (update(pendingMutations)..where((t) => t.id.equals(mutation.id))).write(
        PendingMutationsCompanion(
          attempts: Value(attempts),
          status: Value(status),
          nextAttemptAt: Value(nextAttemptAt),
          lastError: Value(error),
          updatedAt: Value(now),
        ),
      );
      await (update(contacts)..where((t) => t.id.equals(mutation.contactId))).write(
        ContactsCompanion(
          syncStatus: Value(
            status == MutationStatus.failed
                ? ContactSyncStatus.failed
                : ContactSyncStatus.pending,
          ),
          updatedAt: Value(now),
        ),
      );
      return true;
    });
  }

  Future<void> resetMutationForRetry(int id, DateTime now) async {
    await transaction(() async {
      final current = await getMutationRow(id);
      if (current == null) return;
      await (update(pendingMutations)..where((t) => t.id.equals(id))).write(
        PendingMutationsCompanion(
          attempts: const Value(0),
          status: const Value(MutationStatus.pending),
          nextAttemptAt: Value(now),
          lastError: const Value(null),
          revision: Value(current.revision + 1),
          updatedAt: Value(now),
        ),
      );
      await (update(contacts)..where((t) => t.id.equals(current.contactId))).write(
        ContactsCompanion(
          syncStatus: const Value(ContactSyncStatus.pending),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<void> resetAllFailed(DateTime now) async {
    await transaction(() async {
      final failed = await (select(
        pendingMutations,
      )..where((t) => t.status.equalsValue(MutationStatus.failed))).get();
      for (final mutation in failed) {
        await resetMutationForRetry(mutation.id, now);
      }
    });
  }

  Stream<List<QueueEntry>> watchQueueEntries() {
    final query = select(pendingMutations).join([
      leftOuterJoin(contacts, contacts.id.equalsExp(pendingMutations.contactId)),
    ]);
    return query.watch().map((rows) {
      final entries = rows
          .map(
            (row) => QueueEntry(
              mutation: row.readTable(pendingMutations),
              contact: row.readTableOrNull(contacts),
            ),
          )
          .toList()
        ..sort((a, b) => a.mutation.id.compareTo(b.mutation.id));
      return entries;
    });
  }
}
