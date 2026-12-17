import 'dart:async';

import 'package:contacts_manager/core/connectivity/connectivity_service.dart';
import 'package:contacts_manager/data/models/contact_dto.dart';
import 'package:contacts_manager/data/models/users_page_dto.dart';
import 'package:contacts_manager/data/remote/contacts_remote_data_source.dart';
import 'package:contacts_manager/data/sync/sync_engine.dart';
import 'package:contacts_manager/domain/entities/pending_mutation.dart';
import 'package:contacts_manager/domain/entities/sync_queue_item.dart';
import 'package:contacts_manager/domain/repositories/sync_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockContactsRemoteDataSource extends Mock
    implements ContactsRemoteDataSource {}

class FakeClock {
  FakeClock(this.now);

  DateTime now;

  DateTime call() => now;

  void advance(Duration duration) {
    now = now.add(duration);
  }
}

class FakeTimer implements CancelableTimer {
  FakeTimer(this.duration, this.callback);

  final Duration duration;
  final void Function() callback;
  bool cancelled = false;
  bool fired = false;

  void fire() {
    if (cancelled || fired) return;
    fired = true;
    callback();
  }

  @override
  void cancel() {
    cancelled = true;
  }
}

class FakeTimerFactory {
  final List<FakeTimer> timers = [];

  CancelableTimer call(Duration duration, void Function() callback) {
    final timer = FakeTimer(duration, callback);
    timers.add(timer);
    return timer;
  }

  FakeTimer get latest => timers.last;
}

class FakeConnectivityService implements ConnectivityService {
  FakeConnectivityService({this._online = true});

  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  bool _online;

  @override
  Future<bool> get isConnected async => _online;

  @override
  Stream<bool> get onStatusChange async* {
    yield _online;
    yield* _controller.stream;
  }

  void setOnline(bool value) {
    _online = value;
    _controller.add(value);
  }

  @override
  Future<void> dispose() => _controller.close();
}

ContactDto contactDto(
  int id, {
  String? firstName,
  String? lastName,
  String? email,
  String? phone,
  String? image,
  int? age,
  String? gender,
  String? company,
  String? jobTitle,
  String? city,
  String? state,
  String? country,
}) {
  return ContactDto(
    id: id,
    firstName: firstName ?? 'First$id',
    lastName: lastName ?? 'Last$id',
    email: email ?? 'user$id@example.com',
    phone: phone ?? '+1 555-000-$id',
    image: image,
    age: age ?? 30,
    gender: gender ?? 'female',
    company: CompanyDto(
      name: company ?? 'Orbit Labs',
      department: 'Engineering',
      title: jobTitle ?? 'Engineer',
    ),
    address: AddressDto(
      address: '$id Main Street',
      city: city ?? 'Austin',
      state: state ?? 'Texas',
      postalCode: '73301',
      country: country ?? 'United States',
    ),
  );
}

List<ContactDto> contactDtos(int startId, int count, {int? total}) {
  return List.generate(count, (index) => contactDto(startId + index));
}

UsersPageDto usersPage(
  List<ContactDto> users, {
  int? total,
  int skip = 0,
  int limit = 20,
}) {
  return UsersPageDto(
    users: users,
    total: total ?? users.length,
    skip: skip,
    limit: limit,
  );
}

Future<void> settle([int turns = 12]) async {
  for (var i = 0; i < turns; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

class FakeSyncRepository implements SyncRepository {
  FakeSyncRepository([List<SyncQueueItem> initial = const []])
    : _items = List.of(initial);

  final List<SyncQueueItem> _items;
  final StreamController<List<SyncQueueItem>> _controller =
      StreamController<List<SyncQueueItem>>.broadcast();
  final List<int> retriedIds = [];
  int retryAllCalls = 0;
  int flushCalls = 0;

  @override
  Stream<List<SyncQueueItem>> watchQueue() async* {
    yield List<SyncQueueItem>.unmodifiable(_items);
    yield* _controller.stream;
  }

  @override
  Future<void> retryMutation(int mutationId) async {
    retriedIds.add(mutationId);
    _items.removeWhere((item) => item.id == mutationId);
    _emit();
  }

  @override
  Future<void> retryAllFailed() async {
    retryAllCalls++;
    _items.removeWhere((item) => item.isFailed);
    _emit();
  }

  @override
  Future<void> flush() async {
    flushCalls++;
  }

  void emit(List<SyncQueueItem> items) {
    _items
      ..clear()
      ..addAll(items);
    _emit();
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(List<SyncQueueItem>.unmodifiable(_items));
    }
  }

  Future<void> dispose() => _controller.close();
}

SyncQueueItem queueItem({
  required int id,
  String? contactId,
  MutationType type = MutationType.update,
  MutationStatus status = MutationStatus.pending,
  int attempts = 0,
  String contactName = 'Emily Johnson',
  String contactEmail = 'emily.johnson@orbit.dev',
  String? lastError,
  DateTime? nextAttemptAt,
}) {
  final now = DateTime(2026, 3, 1, 10);
  return SyncQueueItem(
    mutation: PendingMutation(
      id: id,
      contactId: contactId ?? '$id',
      type: type,
      attempts: attempts,
      status: status,
      nextAttemptAt: nextAttemptAt ?? now.add(const Duration(seconds: 8)),
      lastError: lastError,
      revision: 1,
      createdAt: now,
      updatedAt: now,
    ),
    contactName: contactName,
    contactEmail: contactEmail,
  );
}
