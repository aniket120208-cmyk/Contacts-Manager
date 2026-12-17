import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';

abstract interface class ConnectivityService {
  Future<bool> get isConnected;

  Stream<bool> get onStatusChange;

  Future<void> dispose();
}

class ConnectivityPlusService implements ConnectivityService {
  ConnectivityPlusService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity() {
    _listen();
  }

  final Connectivity _connectivity;
  final StreamController<bool> _changes = StreamController<bool>.broadcast();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  bool? _lastKnown;

  void _listen() {
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      _publish(_hasConnection(results));
    });
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((result) => result != ConnectivityResult.none);
  }

  void _publish(bool connected) {
    if (_lastKnown == connected) return;
    _lastKnown = connected;
    if (!_changes.isClosed) _changes.add(connected);
  }

  @override
  Future<bool> get isConnected async {
    final connected = _hasConnection(await _connectivity.checkConnectivity());
    _lastKnown ??= connected;
    return connected;
  }

  @override
  Stream<bool> get onStatusChange async* {
    yield await isConnected;
    yield* _changes.stream;
  }

  @override
  Future<void> dispose() async {
    await _subscription?.cancel();
    await _changes.close();
  }
}
