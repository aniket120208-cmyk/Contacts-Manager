import 'dart:async';

import 'package:contacts_manager/core/config/sync_config.dart';
import 'package:contacts_manager/core/error/app_exception.dart';
import 'package:contacts_manager/data/local/app_database.dart';
import 'package:contacts_manager/data/local/contact_dao.dart';
import 'package:contacts_manager/data/repositories/contact_repository_impl.dart';
import 'package:contacts_manager/data/repositories/sync_repository_impl.dart';
import 'package:contacts_manager/data/sync/sync_engine.dart';
import 'package:contacts_manager/data/sync/sync_event.dart';
import 'package:contacts_manager/domain/entities/contact_draft.dart';
import 'package:contacts_manager/domain/entities/pending_mutation.dart';
import 'package:contacts_manager/domain/entities/sync_status.dart';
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
  late FakeTimerFactory timers;
  late FakeConnectivityService connectivity;
  late SyncEngine engine;
  late ContactRepositoryImpl repository;
  late SyncRepositoryImpl syncRepository;
  late List<SyncEvent> events;
  StreamSubscription<SyncEvent>? eventSubscription;

  const draft = ContactDraft(
    firstName: 'Ada',
    lastName: 'Lovelace',
    email: 'ada@orbit.dev',
    phone: '+44 20 7946 0958',
    city: 'London',
  );

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    registerFallbackValue(const ContactDraft());
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    dao = db.contactDao;
    remote = MockContactsRemoteDataSource();
    clock = FakeClock(DateTime(2026, 3, 1, 10));
    timers = FakeTimerFactory();
    connectivity = FakeConnectivityService(online: false);
    engine = SyncEngine(
      dao: dao,
      remote: remote,
      connectivity: connectivity,
      config: const SyncConfig(
        baseBackoff: Duration(seconds: 2),
        maxBackoff: Duration(seconds: 60),
        failureThreshold: 2,
        maxAttempts: 4,
      ),
      clock: clock.call,
      timerFactory: timers.call,
    );
    repository = ContactRepositoryImpl(
      dao: dao,
      remote: remote,
      clock: clock.call,
    );
    syncRepository = SyncRepositoryImpl(
      dao: dao,
      engine: engine,
      clock: clock.call,
    );
    events = [];
    eventSubscription = engine.events.listen(events.add);
  });

  tearDown(() async {
    await eventSubscription?.cancel();
    await engine.dispose();
    await connectivity.dispose();
    await db.close();
  });

  Future<void> seedRemoteContacts() async {
    when(() => remote.fetchUsers(limit: 20, skip: 0)).thenAnswer(
      (_) async => usersPage([
        contactDto(1, firstName: 'Emily', lastName: 'Johnson'),
        contactDto(2, firstName: 'Michael', lastName: 'Williams'),
      ]),
    );
    await repository.fetchPage(limit: 20, skip: 0);
  }

  test('flushes create, update and delete mutations in order', () async {
    await seedRemoteContacts();
    await repository.saveContact(
      id: '1',
      draft: const ContactDraft(
        firstName: 'Emily',
        lastName: 'Edited',
        email: 'emily@orbit.dev',
        phone: '+1 555-000-1',
      ),
    );
    await repository.deleteContact('2');
    final created = await repository.saveContact(draft: draft);

    ContactDraft? sentCreateDraft;
    when(() => remote.updateUser(remoteId: any(named: 'remoteId'), draft: any(named: 'draft')))
        .thenAnswer((_) async {});
    when(() => remote.deleteUser(any())).thenAnswer((_) async {});
    when(() => remote.createUser(any())).thenAnswer((invocation) async {
      sentCreateDraft = invocation.positionalArguments.single as ContactDraft;
    });

    await engine.start();
    await settle();

    verifyInOrder([
      () => remote.updateUser(remoteId: '1', draft: any(named: 'draft')),
      () => remote.deleteUser('2'),
      () => remote.createUser(any()),
    ]);
    expect(sentCreateDraft!.firstName, 'Ada');

    expect(await dao.watchQueueEntries().first, isEmpty);

    final edited = await repository.getContact('1');
    expect(edited!.lastName, 'Edited');
    expect(edited.syncStatus, ContactSyncStatus.synced);

    expect(await repository.getContact('2'), isNull);
    final tombstone = await dao.getContactRowAny('2');
    expect(tombstone!.isDeleted, isTrue);
    expect(tombstone.syncStatus, ContactSyncStatus.synced);

    final syncedCreate = await repository.getContact(created.id);
    expect(syncedCreate!.syncStatus, ContactSyncStatus.synced);
    expect(events, isEmpty);
  });

  test('server failures mark items failed with exponential backoff', () async {
    final created = await repository.saveContact(draft: draft);
    when(() => remote.createUser(any())).thenThrow(const ServerException(503));

    await engine.start();
    await settle();

    var mutation = await dao.getMutationForContact(created.id);
    expect(mutation!.attempts, 1);
    expect(mutation.status, MutationStatus.pending);
    expect(mutation.nextAttemptAt, clock.now.add(const Duration(seconds: 2)));
    expect(mutation.lastError, contains('server'));
    expect((await repository.getContact(created.id))!.syncStatus, ContactSyncStatus.pending);
    expect(events, isEmpty);
    expect(timers.latest.duration, const Duration(seconds: 2));

    clock.advance(const Duration(seconds: 2));
    await engine.flush();
    await settle();

    mutation = await dao.getMutationForContact(created.id);
    expect(mutation!.attempts, 2);
    expect(mutation.status, MutationStatus.failed);
    expect(mutation.nextAttemptAt, clock.now.add(const Duration(seconds: 4)));
    expect((await repository.getContact(created.id))!.syncStatus, ContactSyncStatus.failed);
    expect(events, hasLength(1));
    expect((events.single as SyncItemFailed).exhausted, isFalse);
    expect(timers.latest.duration, const Duration(seconds: 4));

    clock.advance(const Duration(seconds: 4));
    await engine.flush();
    await settle();

    mutation = await dao.getMutationForContact(created.id);
    expect(mutation!.attempts, 3);
    expect(mutation.status, MutationStatus.failed);
    expect(mutation.nextAttemptAt, clock.now.add(const Duration(seconds: 8)));
    expect(events, hasLength(1));
    expect(timers.latest.duration, const Duration(seconds: 8));

    clock.advance(const Duration(seconds: 8));
    await engine.flush();
    await settle();

    mutation = await dao.getMutationForContact(created.id);
    expect(mutation!.attempts, 4);
    expect(mutation.status, MutationStatus.failed);
    expect(events, hasLength(2));
    expect((events.last as SyncItemFailed).exhausted, isTrue);
    expect(timers.latest.cancelled, isTrue);

    clock.advance(const Duration(minutes: 5));
    await engine.flush();
    await settle();
    verify(() => remote.createUser(any())).called(4);
  });

  test('network failures keep items pending, stop the batch and resume on reconnect', () async {
    final first = await repository.saveContact(draft: draft);
    final second = await repository.saveContact(
      draft: draft.copyWith(firstName: 'Grace', email: 'grace@orbit.dev'),
    );
    when(() => remote.createUser(any())).thenThrow(const NetworkException());

    await engine.start();
    await settle();

    verify(() => remote.createUser(any())).called(1);
    final mutation = await dao.getMutationForContact(first.id);
    expect(mutation!.attempts, 0);
    expect(mutation.status, MutationStatus.pending);
    expect(mutation.nextAttemptAt, clock.now.add(const Duration(seconds: 2)));
    expect((await repository.getContact(first.id))!.syncStatus, ContactSyncStatus.pending);
    expect((await repository.getContact(second.id))!.syncStatus, ContactSyncStatus.pending);
    expect(events, isEmpty);

    clearInteractions(remote);
    when(() => remote.createUser(any())).thenAnswer((_) async {});
    connectivity.setOnline(true);
    await settle(20);

    verify(() => remote.createUser(any())).called(2);
    expect(await dao.watchQueueEntries().first, isEmpty);
    expect((await repository.getContact(first.id))!.syncStatus, ContactSyncStatus.synced);
    expect((await repository.getContact(second.id))!.syncStatus, ContactSyncStatus.synced);
  });

  test('scheduled retry timer flushes the queue when backoff elapses', () async {
    final created = await repository.saveContact(draft: draft);
    var calls = 0;
    when(() => remote.createUser(any())).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw const ServerException(500);
    });

    await engine.start();
    await settle();

    expect(await dao.getMutationForContact(created.id), isNotNull);
    expect(timers.timers, hasLength(1));
    expect(timers.latest.duration, const Duration(seconds: 2));

    clock.advance(const Duration(seconds: 2));
    timers.latest.fire();
    await settle(20);

    expect(calls, 2);
    expect(await dao.watchQueueEntries().first, isEmpty);
    expect((await repository.getContact(created.id))!.syncStatus, ContactSyncStatus.synced);
    expect(events, isEmpty);
  });

  test('manual retry resets an exhausted failed mutation and syncs it', () async {
    final created = await repository.saveContact(draft: draft);
    when(() => remote.createUser(any())).thenThrow(const ServerException(500));

    await engine.start();
    await settle();
    for (final seconds in [2, 4, 8]) {
      clock.advance(Duration(seconds: seconds));
      await engine.flush();
      await settle();
    }
    var mutation = await dao.getMutationForContact(created.id);
    expect(mutation!.attempts, 4);
    expect(mutation.status, MutationStatus.failed);

    clearInteractions(remote);
    when(() => remote.createUser(any())).thenAnswer((_) async {});
    await syncRepository.retryMutation(mutation.id);
    await settle(20);

    verify(() => remote.createUser(any())).called(1);
    expect(await dao.watchQueueEntries().first, isEmpty);
    final synced = await repository.getContact(created.id);
    expect(synced!.syncStatus, ContactSyncStatus.synced);
  });

  test('retryAllFailed resets every failed item', () async {
    final first = await repository.saveContact(draft: draft);
    final second = await repository.saveContact(
      draft: draft.copyWith(firstName: 'Grace', email: 'grace@orbit.dev'),
    );
    when(() => remote.createUser(any())).thenThrow(const ServerException(500));

    await engine.start();
    await settle();
    clock.advance(const Duration(seconds: 2));
    await engine.flush();
    await settle();

    expect((await dao.getMutationForContact(first.id))!.status, MutationStatus.failed);
    expect((await dao.getMutationForContact(second.id))!.status, MutationStatus.failed);

    clearInteractions(remote);
    when(() => remote.createUser(any())).thenAnswer((_) async {});
    await syncRepository.retryAllFailed();
    await settle(20);

    verify(() => remote.createUser(any())).called(2);
    expect(await dao.watchQueueEntries().first, isEmpty);
    expect((await repository.getContact(first.id))!.syncStatus, ContactSyncStatus.synced);
    expect((await repository.getContact(second.id))!.syncStatus, ContactSyncStatus.synced);
  });

  test('editing while a create is in flight syncs the latest payload', () async {
    final created = await repository.saveContact(draft: draft);
    final completer = Completer<void>();
    var calls = 0;
    when(() => remote.createUser(any())).thenAnswer((_) {
      calls++;
      if (calls == 1) return completer.future;
      return Future<void>.value();
    });

    await engine.start();
    await settle();

    expect(calls, 1);
    await repository.saveContact(
      id: created.id,
      draft: draft.copyWith(lastName: 'King', city: 'Paris'),
    );
    completer.complete();
    await settle(30);

    expect(calls, 2);
    final captured = verify(() => remote.createUser(captureAny())).captured;
    expect((captured.first as ContactDraft).lastName, 'Lovelace');
    expect((captured.last as ContactDraft).lastName, 'King');
    expect((captured.last as ContactDraft).city, 'Paris');

    expect(await dao.watchQueueEntries().first, isEmpty);
    final synced = await repository.getContact(created.id);
    expect(synced!.lastName, 'King');
    expect(synced.city, 'Paris');
    expect(synced.syncStatus, ContactSyncStatus.synced);
  });

  test('create, edit and delete of an unsynced contact never touches the network', () async {
    final created = await repository.saveContact(draft: draft);
    await repository.saveContact(
      id: created.id,
      draft: draft.copyWith(lastName: 'King'),
    );
    await repository.deleteContact(created.id);

    await engine.start();
    await engine.flush(ignoreSchedule: true);
    await settle();

    verifyNever(() => remote.createUser(any()));
    verifyNever(() => remote.updateUser(remoteId: any(named: 'remoteId'), draft: any(named: 'draft')));
    verifyNever(() => remote.deleteUser(any()));
    expect(await dao.watchQueueEntries().first, isEmpty);
    expect(await repository.getContacts(limit: 20), isEmpty);
  });

  test('local-only contacts sync updates without a network call once online', () async {
    when(() => remote.createUser(any())).thenAnswer((_) async {});
    final created = await repository.saveContact(draft: draft);
    await engine.start();
    await settle();
    expect((await repository.getContact(created.id))!.syncStatus, ContactSyncStatus.synced);

    connectivity.setOnline(false);
    await settle();
    await repository.saveContact(
      id: created.id,
      draft: draft.copyWith(firstName: 'Augusta'),
    );
    await engine.flush();
    await settle();

    var contact = await repository.getContact(created.id);
    expect(contact!.firstName, 'Augusta');
    expect(contact.syncStatus, ContactSyncStatus.pending);
    expect(await dao.getMutationForContact(created.id), isNotNull);
    verifyNever(
      () => remote.updateUser(remoteId: any(named: 'remoteId'), draft: any(named: 'draft')),
    );

    connectivity.setOnline(true);
    await settle(20);

    contact = await repository.getContact(created.id);
    expect(contact!.syncStatus, ContactSyncStatus.synced);
    expect(await dao.watchQueueEntries().first, isEmpty);
    verifyNever(
      () => remote.updateUser(remoteId: any(named: 'remoteId'), draft: any(named: 'draft')),
    );
  });
}
