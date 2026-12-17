import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_config.dart';
import '../../core/config/sync_config.dart';
import '../../core/connectivity/connectivity_service.dart';
import '../../core/network/dio_client.dart';
import '../../data/local/app_database.dart';
import '../../data/local/contact_dao.dart';
import '../../data/remote/contacts_remote_data_source.dart';
import '../../data/remote/dummy_json_contacts_remote_data_source.dart';
import '../../data/repositories/contact_repository_impl.dart';
import '../../data/repositories/sync_repository_impl.dart';
import '../../data/sync/sync_engine.dart';
import '../../data/sync/sync_event.dart';
import '../../domain/repositories/contact_repository.dart';
import '../../domain/repositories/sync_repository.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase.file();
  ref.onDispose(database.close);
  return database;
});

final contactDaoProvider = Provider<ContactDao>((ref) {
  return ref.watch(appDatabaseProvider).contactDao;
});

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  final service = ConnectivityPlusService();
  ref.onDispose(service.dispose);
  return service;
});

final connectivityStatusProvider = StreamProvider<bool>((ref) {
  return ref.watch(connectivityServiceProvider).onStatusChange;
});

final remoteDataSourceProvider = Provider<ContactsRemoteDataSource>((ref) {
  final dio = DioClient.create();
  ref.onDispose(dio.close);
  return DummyJsonContactsRemoteDataSource(dio);
});

final syncConfigProvider = Provider<SyncConfig>((ref) => const SyncConfig());

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final engine = SyncEngine(
    dao: ref.watch(contactDaoProvider),
    remote: ref.watch(remoteDataSourceProvider),
    connectivity: ref.watch(connectivityServiceProvider),
    config: ref.watch(syncConfigProvider),
  );
  ref.onDispose(engine.dispose);
  return engine;
});

final syncEventsProvider = StreamProvider<SyncEvent>((ref) {
  return ref.watch(syncEngineProvider).events;
});

final syncBootstrapProvider = Provider<void>((ref) {
  final engine = ref.watch(syncEngineProvider);
  unawaited(engine.start());
});

final contactRepositoryProvider = Provider<ContactRepository>((ref) {
  final engine = ref.watch(syncEngineProvider);
  return ContactRepositoryImpl(
    dao: ref.watch(contactDaoProvider),
    remote: ref.watch(remoteDataSourceProvider),
    onMutationQueued: () => unawaited(engine.flush()),
  );
});

final syncRepositoryProvider = Provider<SyncRepository>((ref) {
  return SyncRepositoryImpl(
    dao: ref.watch(contactDaoProvider),
    engine: ref.watch(syncEngineProvider),
  );
});

final pageSizeProvider = Provider<int>((ref) => AppConfig.pageSize);

final searchDebounceProvider = Provider<Duration>(
  (ref) => AppConfig.searchDebounce,
);
