import 'dart:convert';

import 'package:contacts_manager/core/config/sync_config.dart';
import 'package:contacts_manager/core/error/app_exception.dart';
import 'package:contacts_manager/data/local/app_database.dart';
import 'package:contacts_manager/data/local/contact_dao.dart';
import 'package:contacts_manager/data/repositories/contact_repository_impl.dart';
import 'package:contacts_manager/data/repositories/sync_repository_impl.dart';
import 'package:contacts_manager/data/sync/sync_engine.dart';
import 'package:contacts_manager/domain/entities/contact_draft.dart';
import 'package:contacts_manager/domain/entities/contact_sort.dart';
import 'package:contacts_manager/domain/entities/pending_mutation.dart';
import 'package:contacts_manager/domain/entities/sync_status.dart';
import 'package:contacts_manager/domain/usecases/save_contact.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/test_fakes.dart';

void main() {
  late AppDatabase db;
  late ContactDao dao;
  late MockContactsRemoteDataSource remote;
  late FakeClock clock;
  late FakeConnectivityService connectivity;
  late SyncEngine engine;
  late ContactRepositoryImpl repository;
  late SyncRepositoryImpl syncRepository;
  var queuedCallbacks = 0;

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    registerFallbackValue(const ContactDraft());
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    dao = db.contactDao;
    remote = MockContactsRemoteDataSource();
    clock = FakeClock(DateTime(2026, 3, 1, 10));
    connectivity = FakeConnectivityService(online: true);
    engine = SyncEngine(
      dao: dao,
      remote: remote,
      connectivity: connectivity,
      config: const SyncConfig(),
      clock: clock.call,
      timerFactory: FakeTimerFactory().call,
    );
    queuedCallbacks = 0;
    repository = ContactRepositoryImpl(
      dao: dao,
      remote: remote,
      onMutationQueued: () => queuedCallbacks++,
      clock: clock.call,
    );
    syncRepository = SyncRepositoryImpl(
      dao: dao,
      engine: engine,
      clock: clock.call,
    );
  });

  tearDown(() async {
    await engine.dispose();
    await connectivity.dispose();
    await db.close();
  });

  test('fetchPage caches the remote page and reports pagination', () async {
    when(() => remote.fetchUsers(limit: 20, skip: 0)).thenAnswer(
      (_) async => usersPage(contactDtos(1, 20), total: 208, skip: 0, limit: 20),
    );

    final page = await repository.fetchPage(limit: 20, skip: 0);

    expect(page.received, 20);
    expect(page.nextSkip, 20);
    expect(page.hasMore, isTrue);
    expect(page.total, 208);

    final contacts = await repository.getContacts(limit: 50);
    expect(contacts, hasLength(20));
    expect(contacts.first.id, '1');
    expect(contacts.first.fullName, 'First1 Last1');
    expect(contacts.first.syncStatus, ContactSyncStatus.synced);
    expect(contacts.first.company, 'Orbit Labs');
    expect(contacts.first.city, 'Austin');
  });

  test('fetchPage stops paginating on a short page', () async {
    when(() => remote.fetchUsers(limit: 20, skip: 200)).thenAnswer(
      (_) async => usersPage(contactDtos(201, 8), total: 208, skip: 200),
    );

    final page = await repository.fetchPage(limit: 20, skip: 200);

    expect(page.received, 8);
    expect(page.hasMore, isFalse);
    expect(page.nextSkip, 208);
  });

  test('fetchPage surfaces network failures without touching the cache', () async {
    when(
      () => remote.fetchUsers(limit: 20, skip: 0),
    ).thenThrow(const NetworkException());

    await expectLater(
      repository.fetchPage(limit: 20, skip: 0),
      throwsA(isA<NetworkException>()),
    );
    expect(await repository.getContacts(limit: 20), isEmpty);
  });

  test('fetchPage uses remote search when a query is supplied', () async {
    when(() => remote.searchUsers(query: 'emma', limit: 20, skip: 0)).thenAnswer(
      (_) async => usersPage([
        contactDto(7, firstName: 'Emma', lastName: 'Stone', email: 'emma@x.com'),
      ], total: 1, skip: 0, limit: 20),
    );

    final page = await repository.fetchPage(limit: 20, skip: 0, query: ' emma ');

    expect(page.received, 1);
    expect(page.hasMore, isFalse);
    final matches = await repository.getContacts(query: 'emma', limit: 20);
    expect(matches.single.email, 'emma@x.com');
  });

  test('offline search filters cached contacts by name and email', () async {
    when(() => remote.fetchUsers(limit: 20, skip: 0)).thenAnswer(
      (_) async => usersPage([
        contactDto(1, firstName: 'Emma', lastName: 'Watson', email: 'emma@hero.com'),
        contactDto(2, firstName: 'Liam', lastName: 'Stone', email: 'liam@orbit.io'),
        contactDto(3, firstName: 'Noah', lastName: 'Patel', email: 'emma.fan@mail.com'),
      ]),
    );
    await repository.fetchPage(limit: 20, skip: 0);

    final byName = await repository.getContacts(query: 'stone', limit: 20);
    expect(byName.map((c) => c.id), ['2']);

    final byFullName = await repository.getContacts(query: 'emma watson', limit: 20);
    expect(byFullName.map((c) => c.id), ['1']);

    final byEmail = await repository.getContacts(query: 'orbit.io', limit: 20);
    expect(byEmail.map((c) => c.id), ['2']);

    final caseInsensitive = await repository.getContacts(query: 'LIAM', limit: 20);
    expect(caseInsensitive.map((c) => c.id), ['2']);

    final none = await repository.getContacts(query: 'zzz', limit: 20);
    expect(none, isEmpty);
  });

  test('sorting by name and city works against local storage', () async {
    when(() => remote.fetchUsers(limit: 20, skip: 0)).thenAnswer(
      (_) async => usersPage([
        contactDto(1, firstName: 'Zoe', lastName: 'Adams', city: 'Boston'),
        contactDto(2, firstName: 'Amy', lastName: 'Zeller', city: 'Denver'),
        contactDto(3, firstName: 'Mia', lastName: 'Brown', city: ''),
      ]),
    );
    await repository.fetchPage(limit: 20, skip: 0);

    final byName = await repository.getContacts(sort: ContactSort.name, limit: 20);
    expect(byName.map((c) => c.firstName), ['Amy', 'Mia', 'Zoe']);

    final byCity = await repository.getContacts(sort: ContactSort.city, limit: 20);
    expect(byCity.map((c) => c.city), ['Boston', 'Denver', isNull]);
  });

  test('creating a contact offline stores it locally and queues a create', () async {
    final saved = await repository.saveContact(
      draft: const ContactDraft(
        firstName: '  Ada ',
        lastName: ' Lovelace ',
        email: ' ada@orbit.dev ',
        phone: '+44 20 7946 0958',
        city: 'London',
      ),
    );

    expect(saved.id, startsWith('local_'));
    expect(saved.firstName, 'Ada');
    expect(saved.email, 'ada@orbit.dev');
    expect(saved.syncStatus, ContactSyncStatus.pending);
    expect(queuedCallbacks, 1);

    final contacts = await repository.getContacts(limit: 20);
    expect(contacts.single.fullName, 'Ada Lovelace');

    final mutation = await dao.getMutationForContact(saved.id);
    expect(mutation, isNotNull);
    expect(mutation!.type, MutationType.create);
    expect(mutation.status, MutationStatus.pending);
    expect(mutation.attempts, 0);
    final payload = ContactDraft.fromJson(
      Map<String, dynamic>.from(jsonDecode(mutation.payload!) as Map),
    );
    expect(payload.firstName, 'Ada');
    expect(payload.city, 'London');

    final queue = await syncRepository.watchQueue().first;
    expect(queue.single.contactName, 'Ada Lovelace');
    expect(queue.single.type, MutationType.create);
  });

  test('editing a not-yet-synced contact coalesces into the create', () async {
    final created = await repository.saveContact(
      draft: const ContactDraft(
        firstName: 'Ada',
        lastName: 'Lovelace',
        email: 'ada@orbit.dev',
        phone: '+44 20 7946 0958',
      ),
    );

    final updated = await repository.saveContact(
      id: created.id,
      draft: const ContactDraft(
        firstName: 'Ada',
        lastName: 'King',
        email: 'ada.king@orbit.dev',
        phone: '+44 20 7946 0958',
        city: 'London',
      ),
    );

    expect(updated.fullName, 'Ada King');
    expect(updated.syncStatus, ContactSyncStatus.pending);

    final queueRows = await dao.watchQueueEntries().first;
    expect(queueRows, hasLength(1));
    expect(queueRows.single.mutation.type, MutationType.create);
    expect(queueRows.single.mutation.revision, 1);
    final payload = ContactDraft.fromJson(
      Map<String, dynamic>.from(jsonDecode(queueRows.single.mutation.payload!) as Map),
    );
    expect(payload.lastName, 'King');
    expect(payload.email, 'ada.king@orbit.dev');
    expect(payload.city, 'London');
  });

  test('deleting a not-yet-synced contact removes it and drops the queue entry', () async {
    final created = await repository.saveContact(
      draft: const ContactDraft(
        firstName: 'Temp',
        lastName: 'Contact',
        email: 'temp@orbit.dev',
        phone: '555 123 4567',
      ),
    );
    await repository.saveContact(
      id: created.id,
      draft: const ContactDraft(
        firstName: 'Temp',
        lastName: 'Edited',
        email: 'temp@orbit.dev',
        phone: '555 123 4567',
      ),
    );

    await repository.deleteContact(created.id);

    expect(await repository.getContacts(limit: 20), isEmpty);
    expect(await repository.getContact(created.id), isNull);
    expect(await dao.getContactRowAny(created.id), isNull);
    expect(await dao.watchQueueEntries().first, isEmpty);
  });

  test('edit then delete on a remote contact keeps only a delete mutation', () async {
    when(() => remote.fetchUsers(limit: 20, skip: 0)).thenAnswer(
      (_) async => usersPage([contactDto(1, firstName: 'Emily', lastName: 'J')]),
    );
    await repository.fetchPage(limit: 20, skip: 0);

    await repository.saveContact(
      id: '1',
      draft: const ContactDraft(
        firstName: 'Emily',
        lastName: 'Edited',
        email: 'user1@example.com',
        phone: '+1 555-000-1',
      ),
    );
    var mutation = await dao.getMutationForContact('1');
    expect(mutation!.type, MutationType.update);
    expect(mutation.revision, 0);

    await repository.deleteContact('1');

    expect(await repository.getContacts(limit: 20), isEmpty);
    expect(await repository.watchContact('1').first, isNull);

    mutation = await dao.getMutationForContact('1');
    expect(mutation!.type, MutationType.delete);
    expect(mutation.payload, isNull);
    expect(mutation.revision, 1);

    final tombstone = await dao.getContactRowAny('1');
    expect(tombstone, isNotNull);
    expect(tombstone!.isDeleted, isTrue);
    expect(tombstone.syncStatus, ContactSyncStatus.pending);
  });

  test('refreshing does not overwrite a pending local edit', () async {
    when(() => remote.fetchUsers(limit: 20, skip: 0)).thenAnswer(
      (_) async => usersPage([contactDto(1, firstName: 'Emily', lastName: 'Johnson')]),
    );
    await repository.fetchPage(limit: 20, skip: 0);
    await repository.saveContact(
      id: '1',
      draft: const ContactDraft(
        firstName: 'Emily',
        lastName: 'Locally Edited',
        email: 'user1@example.com',
        phone: '+1 555-000-1',
      ),
    );

    await repository.fetchPage(limit: 20, skip: 0);

    final contact = await repository.getContact('1');
    expect(contact!.lastName, 'Locally Edited');
    expect(contact.syncStatus, ContactSyncStatus.pending);
    expect((await dao.getMutationForContact('1'))!.type, MutationType.update);
  });

  test('a deleted contact is not resurrected by a refresh', () async {
    when(() => remote.fetchUsers(limit: 20, skip: 0)).thenAnswer(
      (_) async => usersPage([
        contactDto(1, firstName: 'Emily', lastName: 'Johnson'),
        contactDto(2, firstName: 'Michael', lastName: 'Williams'),
      ]),
    );
    await repository.fetchPage(limit: 20, skip: 0);
    await repository.deleteContact('1');

    await repository.fetchPage(limit: 20, skip: 0);

    final contacts = await repository.getContacts(limit: 20);
    expect(contacts.map((c) => c.id), ['2']);
    final tombstone = await dao.getContactRowAny('1');
    expect(tombstone!.isDeleted, isTrue);
  });

  test('updating a missing contact throws NotFoundException', () async {
    await expectLater(
      repository.saveContact(
        id: 'missing',
        draft: const ContactDraft(
          firstName: 'Ghost',
          email: 'ghost@orbit.dev',
          phone: '555 123 4567',
        ),
      ),
      throwsA(isA<NotFoundException>()),
    );
  });

  test('SaveContact validates fields before hitting the repository', () async {
    final useCase = SaveContact(repository);
    await expectLater(
      Future.sync(() => useCase(draft: const ContactDraft(firstName: ' ', email: 'bad', phone: 'abc'))),
      throwsA(
        isA<ValidationException>().having(
          (e) => e.fieldErrors.keys,
          'fields',
          containsAll(['firstName', 'email', 'phone']),
        ),
      ),
    );
    expect(queuedCallbacks, 0);
    expect(await repository.getContacts(limit: 20), isEmpty);
  });
}
