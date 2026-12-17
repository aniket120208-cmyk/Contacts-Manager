import 'package:contacts_manager/app/app.dart';
import 'package:contacts_manager/data/local/app_database.dart';
import 'package:contacts_manager/data/repositories/contact_repository_impl.dart';
import 'package:contacts_manager/data/sync/sync_event.dart';
import 'package:contacts_manager/domain/entities/sync_queue_item.dart';
import 'package:contacts_manager/presentation/providers/app_providers.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_fakes.dart';

class OrbitHarness {
  OrbitHarness({
    required this.db,
    required this.remote,
    required this.connectivity,
    required this.syncRepository,
    required this.preferences,
    required this.clock,
  });

  final AppDatabase db;
  final MockContactsRemoteDataSource remote;
  final FakeConnectivityService connectivity;
  final FakeSyncRepository syncRepository;
  final SharedPreferences preferences;
  final FakeClock clock;

  List<Override> get overrides => [
    sharedPreferencesProvider.overrideWithValue(preferences),
    appDatabaseProvider.overrideWithValue(db),
    remoteDataSourceProvider.overrideWithValue(remote),
    connectivityServiceProvider.overrideWithValue(connectivity),
    syncBootstrapProvider.overrideWith((ref) {}),
    syncEventsProvider.overrideWith((ref) => const Stream<SyncEvent>.empty()),
    contactRepositoryProvider.overrideWith(
      (ref) => ContactRepositoryImpl(
        dao: db.contactDao,
        remote: remote,
        clock: clock.call,
      ),
    ),
    syncRepositoryProvider.overrideWithValue(syncRepository),
  ];

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const OrbitApp()),
    );
  }
}

Future<OrbitHarness> createOrbitHarness({
  bool online = true,
  List<SyncQueueItem> queue = const [],
  Map<String, Object> initialPreferences = const {},
}) async {
  SharedPreferences.setMockInitialValues(initialPreferences);
  final preferences = await SharedPreferences.getInstance();
  final db = AppDatabase(NativeDatabase.memory());
  final remote = MockContactsRemoteDataSource();
  final connectivity = FakeConnectivityService(online: online);
  final syncRepository = FakeSyncRepository(queue);
  final clock = FakeClock(DateTime(2026, 3, 1, 10));
  addTearDown(() async {
    await syncRepository.dispose();
    await connectivity.dispose();
    await db.close();
  });
  return OrbitHarness(
    db: db,
    remote: remote,
    connectivity: connectivity,
    syncRepository: syncRepository,
    preferences: preferences,
    clock: clock,
  );
}

Future<void> pumpTurns(WidgetTester tester, [int turns = 10]) async {
  for (var i = 0; i < turns; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

Future<void> unmountOrbitApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 20));
}

void orbitTest(
  String description,
  Future<void> Function(WidgetTester tester) body,
) {
  testWidgets(description, (tester) async {
    try {
      await body(tester);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 20));
      await tester.pump(const Duration(milliseconds: 20));
    }
  });
}
