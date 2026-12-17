import 'dart:async';

import 'package:contacts_manager/core/config/sync_config.dart';
import 'package:contacts_manager/core/error/app_exception.dart';
import 'package:contacts_manager/data/local/app_database.dart';
import 'package:contacts_manager/data/models/users_page_dto.dart';
import 'package:contacts_manager/data/repositories/contact_repository_impl.dart';
import 'package:contacts_manager/data/repositories/sync_repository_impl.dart';
import 'package:contacts_manager/data/sync/sync_engine.dart';
import 'package:contacts_manager/domain/entities/contact_sort.dart';
import 'package:contacts_manager/presentation/providers/app_providers.dart';
import 'package:contacts_manager/presentation/providers/contacts_list_controller.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/test_fakes.dart';

void main() {
  late AppDatabase db;
  late MockContactsRemoteDataSource remote;
  late FakeConnectivityService connectivity;
  late FakeClock clock;
  late SyncEngine engine;
  late ProviderContainer container;
  var started = false;

  void start() {
    if (started) return;
    started = true;
    container.listen(
      contactsListControllerProvider,
      (previous, next) {},
      fireImmediately: true,
    );
  }

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    started = false;
    db = AppDatabase(NativeDatabase.memory());
    remote = MockContactsRemoteDataSource();
    connectivity = FakeConnectivityService(online: true);
    clock = FakeClock(DateTime(2026, 3, 1, 10));
    engine = SyncEngine(
      dao: db.contactDao,
      remote: remote,
      connectivity: connectivity,
      config: const SyncConfig(),
    );
    final repository = ContactRepositoryImpl(
      dao: db.contactDao,
      remote: remote,
      clock: clock.call,
    );
    final syncRepository = SyncRepositoryImpl(
      dao: db.contactDao,
      engine: engine,
      clock: clock.call,
    );
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        remoteDataSourceProvider.overrideWithValue(remote),
        connectivityServiceProvider.overrideWithValue(connectivity),
        contactRepositoryProvider.overrideWithValue(repository),
        syncRepositoryProvider.overrideWithValue(syncRepository),
        pageSizeProvider.overrideWithValue(2),
        searchDebounceProvider.overrideWithValue(const Duration(milliseconds: 25)),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await engine.dispose();
      await connectivity.dispose();
      await db.close();
    });
  });

  ContactsListState readState() {
    start();
    return container.read(contactsListControllerProvider);
  }

  ContactsListController readController() {
    start();
    return container.read(contactsListControllerProvider.notifier);
  }

  test('starts in the loading state and loads the first page from remote into the local cache', () async {
    when(() => remote.fetchUsers(limit: 2, skip: 0)).thenAnswer(
      (_) async => usersPage(
        [
          contactDto(1, firstName: 'Emily', lastName: 'Johnson'),
          contactDto(2, firstName: 'Michael', lastName: 'Williams'),
        ],
        total: 5,
        limit: 2,
      ),
    );

    expect(readState().isInitialLoading, isTrue);
    expect(readState().contacts, isEmpty);

    await settle(20);

    final state = readState();
    expect(state.isInitialLoading, isFalse);
    expect(state.contacts.map((c) => c.fullName), ['Emily Johnson', 'Michael Williams']);
    expect(state.hasMoreRemote, isTrue);
    expect(state.remoteSkip, 2);
    expect(state.error, isNull);
    expect(
      await db.contactDao.getVisibleRows(
        query: '',
        sort: ContactSort.name,
        limit: 10,
      ),
      hasLength(2),
    );
  });

  test('loadMore appends the next remote page and stops at the end', () async {
    when(() => remote.fetchUsers(limit: 2, skip: 0)).thenAnswer(
      (_) async => usersPage(
        [
          contactDto(1, firstName: 'Anna', lastName: 'One'),
          contactDto(2, firstName: 'Ben', lastName: 'Two'),
        ],
        total: 5,
        limit: 2,
      ),
    );
    when(() => remote.fetchUsers(limit: 2, skip: 2)).thenAnswer(
      (_) async => usersPage(
        [
          contactDto(3, firstName: 'Cara', lastName: 'Three'),
          contactDto(4, firstName: 'Dan', lastName: 'Four'),
        ],
        total: 5,
        skip: 2,
        limit: 2,
      ),
    );
    when(() => remote.fetchUsers(limit: 2, skip: 4)).thenAnswer(
      (_) async => usersPage(
        [contactDto(5, firstName: 'Eve', lastName: 'Five')],
        total: 5,
        skip: 4,
        limit: 2,
      ),
    );

    start();
    await settle(20);

    await readController().loadMore();
    await settle(20);

    var state = readState();
    expect(state.contacts, hasLength(4));
    expect(state.remoteSkip, 4);
    expect(state.hasMoreRemote, isTrue);
    expect(state.isLoadingMore, isFalse);

    await readController().loadMore();
    await settle(20);

    state = readState();
    expect(state.contacts.map((c) => c.firstName), ['Anna', 'Ben', 'Cara', 'Dan', 'Eve']);
    expect(state.remoteSkip, 5);
    expect(state.hasMoreRemote, isFalse);
    verify(() => remote.fetchUsers(limit: 2, skip: 4)).called(1);

    await readController().loadMore();
    await settle(5);
    verifyNever(() => remote.fetchUsers(limit: 2, skip: 6));
  });

  test('search is debounced and only the last query hits the remote', () async {
    when(() => remote.fetchUsers(limit: 2, skip: 0)).thenAnswer(
      (_) async => usersPage(
        [
          contactDto(1, firstName: 'Emily', lastName: 'Johnson'),
          contactDto(2, firstName: 'Michael', lastName: 'Williams'),
        ],
        total: 2,
        limit: 2,
      ),
    );
    when(
      () => remote.searchUsers(
        query: any(named: 'query'),
        limit: any(named: 'limit'),
        skip: any(named: 'skip'),
      ),
    ).thenAnswer((invocation) async {
      final skip = invocation.namedArguments[#skip] as int;
      final limit = invocation.namedArguments[#limit] as int;
      return usersPage(
        [contactDto(1, firstName: 'Emily', lastName: 'Stone', email: 'emily.stone@orbit.dev')],
        total: 1,
        skip: skip,
        limit: limit,
      );
    });

    start();
    await settle(20);

    final controller = readController();
    controller.onSearchChanged('e');
    controller.onSearchChanged('em');
    controller.onSearchChanged('emi');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    verifyNever(
      () => remote.searchUsers(
        query: any(named: 'query'),
        limit: any(named: 'limit'),
        skip: any(named: 'skip'),
      ),
    );
    expect(readState().query, '');

    await Future<void>.delayed(const Duration(milliseconds: 30));
    await settle(20);

    verify(
      () => remote.searchUsers(query: 'emi', limit: 2, skip: 0),
    ).called(1);
    final state = readState();
    expect(state.query, 'emi');
    expect(state.isSearching, isTrue);
    expect(state.isSearchingRemote, isFalse);
    expect(state.contacts.map((c) => c.fullName), ['Emily Stone']);
    expect(state.hasMoreRemote, isFalse);

    controller.onSearchSubmitted('emily');
    await settle(20);
    verify(
      () => remote.searchUsers(query: 'emily', limit: 2, skip: 0),
    ).called(1);
    expect(readState().query, 'emily');

    controller.clearSearch();
    await settle(20);
    expect(readState().query, '');
    expect(readState().contacts, hasLength(2));
  });

  test('stale search responses cannot overwrite the latest query', () async {
    when(() => remote.fetchUsers(limit: 2, skip: 0)).thenAnswer(
      (_) async => usersPage(
        [
          contactDto(1, firstName: 'Emily', lastName: 'Johnson'),
          contactDto(2, firstName: 'Michael', lastName: 'Williams'),
        ],
        total: 2,
        limit: 2,
      ),
    );
    final slow = Completer<UsersPageDto>();
    final fast = Completer<UsersPageDto>();
    when(
      () => remote.searchUsers(query: 'a', limit: 2, skip: 0),
    ).thenAnswer((_) => slow.future);
    when(
      () => remote.searchUsers(query: 'ab', limit: 2, skip: 0),
    ).thenAnswer((_) => fast.future);

    start();
    await settle(20);

    final controller = readController();
    controller.onSearchChanged('a');
    await Future<void>.delayed(const Duration(milliseconds: 35));
    await settle(10);

    controller.onSearchChanged('ab');
    await Future<void>.delayed(const Duration(milliseconds: 35));
    await settle(10);

    fast.complete(
      usersPage(
        [contactDto(5, firstName: 'Abigail', lastName: 'Fast')],
        total: 1,
        limit: 2,
      ),
    );
    await settle(20);

    expect(readState().query, 'ab');
    expect(readState().contacts.map((c) => c.fullName), ['Abigail Fast']);
    expect(readState().remoteSkip, 1);
    expect(readState().hasMoreRemote, isFalse);

    slow.complete(
      usersPage(
        [contactDto(6, firstName: 'Aaron', lastName: 'Slow')],
        total: 1,
        limit: 2,
      ),
    );
    await settle(30);

    final state = readState();
    expect(state.query, 'ab');
    expect(state.contacts.map((c) => c.fullName), ['Abigail Fast']);
    expect(state.remoteSkip, 1);
    expect(state.hasMoreRemote, isFalse);
  });

  test('offline search falls back to contacts saved on the device', () async {
    when(() => remote.fetchUsers(limit: 2, skip: 0)).thenAnswer(
      (_) async => usersPage(
        [
          contactDto(1, firstName: 'Emily', lastName: 'Johnson'),
          contactDto(2, firstName: 'Michael', lastName: 'Williams'),
        ],
        total: 2,
        limit: 2,
      ),
    );
    when(
      () => remote.searchUsers(
        query: any(named: 'query'),
        limit: any(named: 'limit'),
        skip: any(named: 'skip'),
      ),
    ).thenThrow(const NetworkException());

    start();
    await settle(20);

    connectivity.setOnline(false);
    await settle(10);

    final controller = readController();
    controller.onSearchChanged('emily');
    await Future<void>.delayed(const Duration(milliseconds: 40));
    await settle(20);

    var state = readState();
    expect(state.query, 'emily');
    expect(state.searchOffline, isTrue);
    expect(state.isSearchingRemote, isFalse);
    expect(state.contacts.map((c) => c.fullName), ['Emily Johnson']);
    expect(state.hasMoreRemote, isFalse);

    controller.onSearchChanged('nobody');
    await Future<void>.delayed(const Duration(milliseconds: 40));
    await settle(20);

    state = readState();
    expect(state.query, 'nobody');
    expect(state.contacts, isEmpty);
    expect(state.searchOffline, isTrue);
  });

  test('refresh resyncs the first page and surfaces a notice when it fails', () async {
    var refreshCalls = 0;
    when(() => remote.fetchUsers(limit: 2, skip: 0)).thenAnswer((_) async {
      refreshCalls++;
      return usersPage(
        [
          contactDto(
            1,
            firstName: 'Emily',
            lastName: refreshCalls > 1 ? 'Refreshed' : 'Johnson',
          ),
          contactDto(2, firstName: 'Michael', lastName: 'Williams'),
        ],
        total: 4,
        limit: 2,
      );
    });
    when(() => remote.fetchUsers(limit: 2, skip: 2)).thenAnswer(
      (_) async => usersPage(
        [
          contactDto(3, firstName: 'Cara', lastName: 'Three'),
          contactDto(4, firstName: 'Dan', lastName: 'Four'),
        ],
        total: 4,
        skip: 2,
        limit: 2,
      ),
    );

    start();
    await settle(20);
    await readController().loadMore();
    await settle(20);
    expect(readState().contacts, hasLength(4));
    expect(readState().hasMoreRemote, isFalse);

    await readController().refresh();
    await settle(20);

    var state = readState();
    expect(state.contacts, hasLength(4));
    expect(state.contacts.map((c) => c.fullName), contains('Emily Refreshed'));
    expect(state.remoteSkip, 2);
    expect(state.hasMoreRemote, isTrue);
    expect(state.notice, isNull);
    verify(() => remote.fetchUsers(limit: 2, skip: 0)).called(2);

    when(() => remote.fetchUsers(limit: 2, skip: 0)).thenThrow(
      const NetworkException(),
    );
    await readController().refresh();
    await settle(20);

    state = readState();
    expect(state.contacts, hasLength(4));
    expect(state.notice, 'You\'re offline. Showing saved contacts.');
    expect(state.remoteSkip, 2);

    readController().clearNotice();
    expect(readState().notice, isNull);

    when(() => remote.fetchUsers(limit: 2, skip: 0)).thenAnswer(
      (_) async => usersPage(
        [contactDto(1, firstName: 'Emily', lastName: 'Back Online')],
        total: 4,
        limit: 2,
      ),
    );
    connectivity.setOnline(false);
    await settle(10);
    connectivity.setOnline(true);
    await settle(40);

    state = readState();
    expect(state.contacts.map((c) => c.fullName), contains('Emily Back Online'));
    expect(state.notice, isNull);
  });

  test('refresh failure on an empty cache shows the error state and reconnects automatically', () async {
    var calls = 0;
    when(() => remote.fetchUsers(limit: 2, skip: 0)).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw const NetworkException();
      return usersPage(
        [contactDto(1, firstName: 'Emily', lastName: 'Johnson')],
        total: 1,
        limit: 2,
      );
    });

    connectivity.setOnline(false);
    start();
    await settle(20);

    var state = readState();
    expect(state.isInitialLoading, isFalse);
    expect(state.contacts, isEmpty);
    expect(state.error, isA<NetworkException>());

    connectivity.setOnline(true);
    await settle(40);

    state = readState();
    expect(state.error, isNull);
    expect(state.contacts.map((c) => c.fullName), ['Emily Johnson']);
    verify(() => remote.fetchUsers(limit: 2, skip: 0)).called(2);
  });

  test('sorting switches between name and city using the local database only', () async {
    when(() => remote.fetchUsers(limit: 2, skip: 0)).thenAnswer(
      (_) async => usersPage(
        [
          contactDto(1, firstName: 'Zoe', lastName: 'Zeta', city: 'Austin'),
          contactDto(2, firstName: 'Amy', lastName: 'Alpha', city: 'Boston'),
        ],
        total: 2,
        limit: 2,
      ),
    );

    start();
    await settle(20);
    expect(readState().contacts.map((c) => c.firstName), ['Amy', 'Zoe']);

    clearInteractions(remote);
    readController().setSort(ContactSort.city);
    await settle(20);

    final state = readState();
    expect(state.sort, ContactSort.city);
    expect(state.contacts.map((c) => c.firstName), ['Zoe', 'Amy']);
    verifyNever(() => remote.fetchUsers(limit: any(named: 'limit'), skip: any(named: 'skip')));
  });
}
