import 'dart:async';

import 'package:contacts_manager/core/connectivity/connectivity_service.dart';
import 'package:contacts_manager/data/models/contact_dto.dart';
import 'package:contacts_manager/data/models/users_page_dto.dart';
import 'package:contacts_manager/data/remote/contacts_remote_data_source.dart';
import 'package:contacts_manager/data/sync/sync_engine.dart';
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
  FakeConnectivityService({bool online = true}) : _online = online;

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
