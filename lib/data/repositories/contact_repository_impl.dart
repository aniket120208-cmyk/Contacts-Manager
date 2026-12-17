import 'dart:math';

import '../../core/error/app_exception.dart';
import '../../domain/entities/contact.dart';
import '../../domain/entities/contact_draft.dart';
import '../../domain/entities/contact_sort.dart';
import '../../domain/entities/contacts_page.dart';
import '../../domain/entities/sync_status.dart';
import '../../domain/repositories/contact_repository.dart';
import '../local/app_database.dart';
import '../local/contact_dao.dart';
import '../mappers/contact_mapper.dart';
import '../mappers/contact_row_mapper.dart';
import '../models/users_page_dto.dart';
import '../remote/contacts_remote_data_source.dart';

class ContactRepositoryImpl implements ContactRepository {
  ContactRepositoryImpl({
    required this._dao,
    required this._remote,
    this._onMutationQueued,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final ContactDao _dao;
  final ContactsRemoteDataSource _remote;
  final void Function()? _onMutationQueued;
  final DateTime Function() _clock;
  final Random _random = Random();

  @override
  Stream<List<Contact>> watchContacts({
    String query = '',
    ContactSort sort = ContactSort.name,
    required int limit,
  }) {
    return _dao
        .watchVisibleRows(query: query, sort: sort, limit: limit)
        .map((rows) => rows.map((row) => row.toDomain()).toList());
  }

  @override
  Future<List<Contact>> getContacts({
    String query = '',
    ContactSort sort = ContactSort.name,
    required int limit,
  }) async {
    final rows = await _dao.getVisibleRows(query: query, sort: sort, limit: limit);
    return rows.map((row) => row.toDomain()).toList();
  }

  @override
  Stream<Contact?> watchContact(String id) {
    return _dao.watchContactRow(id).map((row) => row?.toDomain());
  }

  @override
  Future<Contact?> getContact(String id) async {
    final row = await _dao.getContactRow(id);
    return row?.toDomain();
  }

  @override
  Future<ContactsPage> fetchPage({
    required int limit,
    required int skip,
    String query = '',
  }) async {
    final trimmed = query.trim();
    final UsersPageDto page;
    try {
      page = trimmed.isEmpty
          ? await _remote.fetchUsers(limit: limit, skip: skip)
          : await _remote.searchUsers(query: trimmed, limit: limit, skip: skip);
    } on AppException {
      rethrow;
    } catch (_) {
      throw const UnknownException();
    }
    final now = _clock();
    final rows = <ContactRow>[];
    for (final dto in page.users) {
      rows.add(contactRowFromDomain(ContactMapper.fromDto(dto, now: now)));
    }
    await _dao.upsertRemoteContacts(rows);
    final received = page.users.length;
    final nextSkip = page.skip + received;
    final hasMore = received >= limit && nextSkip < page.total;
    return ContactsPage(
      received: received,
      total: page.total,
      nextSkip: nextSkip,
      hasMore: hasMore,
    );
  }

  @override
  Future<Contact> saveContact({String? id, required ContactDraft draft}) async {
    final now = _clock();
    final normalized = draft.normalized();
    if (id == null) {
      final contact = Contact(
        id: _newLocalId(now),
        firstName: normalized.firstName,
        lastName: normalized.lastName,
        email: normalized.email,
        phone: normalized.phone,
        company: normalized.company,
        jobTitle: normalized.jobTitle,
        department: normalized.department,
        addressLine: normalized.addressLine,
        city: normalized.city,
        state: normalized.state,
        postalCode: normalized.postalCode,
        country: normalized.country,
        syncStatus: ContactSyncStatus.pending,
        createdAt: now,
        updatedAt: now,
      );
      await _dao.insertNewContact(
        contactRowFromDomain(contact),
        normalized,
        now,
      );
      _onMutationQueued?.call();
      return contact;
    }
    final existingRow = await _dao.getContactRow(id);
    if (existingRow == null) throw const NotFoundException();
    final existing = existingRow.toDomain();
    final updated = existing.copyWith(
      firstName: normalized.firstName,
      lastName: normalized.lastName,
      email: normalized.email,
      phone: normalized.phone,
      company: normalized.company,
      jobTitle: normalized.jobTitle,
      department: normalized.department,
      addressLine: normalized.addressLine,
      city: normalized.city,
      state: normalized.state,
      postalCode: normalized.postalCode,
      country: normalized.country,
      syncStatus: ContactSyncStatus.pending,
      updatedAt: now,
    );
    await _dao.updateContactWithMutation(
      contactRowFromDomain(updated),
      normalized,
      now,
    );
    _onMutationQueued?.call();
    return updated;
  }

  @override
  Future<void> deleteContact(String id) async {
    final existingRow = await _dao.getContactRow(id);
    if (existingRow == null) return;
    await _dao.deleteContactOptimistic(existing: existingRow, now: _clock());
    _onMutationQueued?.call();
  }

  String _newLocalId(DateTime now) {
    final suffix = _random.nextInt(1 << 32).toRadixString(16);
    return 'local_${now.microsecondsSinceEpoch}_$suffix';
  }
}
