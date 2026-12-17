import 'dart:async';
import 'dart:convert';

import '../../core/config/sync_config.dart';
import '../../core/connectivity/connectivity_service.dart';
import '../../core/error/app_exception.dart';
import '../../domain/entities/contact_draft.dart';
import '../../domain/entities/pending_mutation.dart';
import '../local/app_database.dart';
import '../local/contact_dao.dart';
import '../remote/contacts_remote_data_source.dart';
import 'sync_event.dart';

typedef SyncClock = DateTime Function();
typedef SyncTimerFactory =
    CancelableTimer Function(Duration duration, void Function() callback);

abstract interface class CancelableTimer {
  void cancel();
}

class _RealTimer implements CancelableTimer {
  _RealTimer(Duration duration, void Function() callback)
    : _timer = Timer(duration, callback);

  final Timer _timer;

  @override
  void cancel() => _timer.cancel();
}

class SyncEngine {
  SyncEngine({
    required this._dao,
    required this._remote,
    required this._connectivity,
    required this._config,
    SyncClock? clock,
    SyncTimerFactory? timerFactory,
  }) : _clock = clock ?? DateTime.now,
       _timerFactory = timerFactory ?? _RealTimer.new;

  final ContactDao _dao;
  final ContactsRemoteDataSource _remote;
  final ConnectivityService _connectivity;
  final SyncConfig _config;
  final SyncClock _clock;
  final SyncTimerFactory _timerFactory;
  final StreamController<SyncEvent> _events =
      StreamController<SyncEvent>.broadcast();

  StreamSubscription<bool>? _connectivitySubscription;
  CancelableTimer? _retryTimer;
  bool _started = false;
  bool _disposed = false;
  bool _flushing = false;
  bool _flushRequested = false;
  bool _ignoreScheduleOnce = false;
  bool? _lastOnline;
  int _networkFailures = 0;
  int _scheduleToken = 0;

  Stream<SyncEvent> get events => _events.stream;

  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    _connectivitySubscription = _connectivity.onStatusChange.listen((online) {
      if (_disposed) return;
      final wasOnline = _lastOnline;
      _lastOnline = online;
      if (!online || wasOnline != false) return;
      _networkFailures = 0;
      unawaited(flush(ignoreSchedule: true));
    });
    unawaited(flush());
  }

  Future<void> flush({bool ignoreSchedule = false}) async {
    if (_disposed) return;
    if (ignoreSchedule) _ignoreScheduleOnce = true;
    if (_flushing) {
      _flushRequested = true;
      return;
    }
    _flushing = true;
    try {
      do {
        _flushRequested = false;
        final ignore = _ignoreScheduleOnce;
        _ignoreScheduleOnce = false;
        await _flushDue(ignoreSchedule: ignore);
      } while (_flushRequested && !_disposed);
    } finally {
      _flushing = false;
      if (!_disposed) unawaited(_scheduleNextRetry());
    }
  }

  Future<void> _flushDue({required bool ignoreSchedule}) async {
    final now = _clock();
    final due = await _dao.getDueMutations(
      now: now,
      maxAttempts: _config.maxAttempts,
      includeScheduledPending: ignoreSchedule,
    );
    for (final mutation in due) {
      if (_disposed) return;
      final contact = await _dao.getContactRowAny(mutation.contactId);
      if (contact == null) {
        await _dao.deleteMutation(mutation.id);
        continue;
      }
      try {
        await _execute(mutation, contact);
        _networkFailures = 0;
        final applied = await _dao.completeMutation(
          mutation: mutation,
          now: _clock(),
        );
        if (!applied) _flushRequested = true;
      } on AppException catch (error) {
        final shouldContinue = await _handleFailure(mutation, contact, error);
        if (!shouldContinue) return;
      }
    }
  }

  Future<void> _execute(
    PendingMutationRow mutation,
    ContactRow contact,
  ) async {
    switch (mutation.type) {
      case MutationType.create:
        await _remote.createUser(_decodeDraft(mutation));
      case MutationType.update:
        final draft = _decodeDraft(mutation);
        if (contact.remoteId == null) {
          if (!await _connectivity.isConnected) throw const NetworkException();
          return;
        }
        await _remote.updateUser(remoteId: contact.remoteId!, draft: draft);
      case MutationType.delete:
        if (contact.remoteId == null) {
          if (!await _connectivity.isConnected) throw const NetworkException();
          return;
        }
        await _remote.deleteUser(contact.remoteId!);
    }
  }

  ContactDraft _decodeDraft(PendingMutationRow mutation) {
    final payload = mutation.payload;
    if (payload == null) {
      throw const ParseException('The queued change is missing its details.');
    }
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map<String, dynamic>) throw const FormatException();
      return ContactDraft.fromJson(decoded);
    } catch (_) {
      throw const ParseException('The queued change could not be read.');
    }
  }

  Future<bool> _handleFailure(
    PendingMutationRow mutation,
    ContactRow contact,
    AppException error,
  ) async {
    final current = await _dao.getMutationRow(mutation.id);
    if (current == null) return true;
    if (current.revision != mutation.revision) {
      _flushRequested = true;
      return !_isNetworkError(error);
    }
    final now = _clock();
    if (_isNetworkError(error)) {
      _networkFailures++;
      final nextAttemptAt = now.add(
        _config.backoffForAttempt(_networkFailures),
      );
      final applied = await _dao.recordMutationFailure(
        mutation: current,
        attempts: current.attempts,
        status: current.status,
        nextAttemptAt: nextAttemptAt,
        error: error.message,
        now: now,
      );
      if (!applied) _flushRequested = true;
      return false;
    }
    final attempts = current.attempts + 1;
    final exhausted = attempts >= _config.maxAttempts;
    final status = attempts >= _config.failureThreshold
        ? MutationStatus.failed
        : MutationStatus.pending;
    final nextAttemptAt = exhausted
        ? now
        : now.add(_config.backoffForAttempt(attempts));
    final applied = await _dao.recordMutationFailure(
      mutation: current,
      attempts: attempts,
      status: status,
      nextAttemptAt: nextAttemptAt,
      error: error.message,
      now: now,
    );
    if (!applied) {
      _flushRequested = true;
      return true;
    }
    final becameFailed =
        current.status != MutationStatus.failed &&
        status == MutationStatus.failed;
    if (becameFailed || exhausted) {
      _emit(
        SyncItemFailed(
          mutation: _mutationFromRow(
            await _dao.getMutationRow(current.id) ?? current,
          ),
          contactName: _displayName(contact),
          error: error,
          exhausted: exhausted,
        ),
      );
    }
    return true;
  }

  bool _isNetworkError(AppException error) {
    return error is NetworkException || error is RequestTimeoutException;
  }

  String _displayName(ContactRow contact) {
    final name = '${contact.firstName} ${contact.lastName}'.trim();
    return name.isEmpty ? 'Unnamed contact' : name;
  }

  PendingMutation _mutationFromRow(PendingMutationRow row) {
    ContactDraft? payload;
    final rawPayload = row.payload;
    if (rawPayload != null) {
      try {
        final decoded = jsonDecode(rawPayload);
        if (decoded is Map<String, dynamic>) {
          payload = ContactDraft.fromJson(decoded);
        }
      } catch (_) {
        payload = null;
      }
    }
    return PendingMutation(
      id: row.id,
      contactId: row.contactId,
      type: row.type,
      payload: payload,
      attempts: row.attempts,
      status: row.status,
      nextAttemptAt: row.nextAttemptAt,
      lastError: row.lastError,
      revision: row.revision,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  void _emit(SyncEvent event) {
    if (!_events.isClosed) _events.add(event);
  }

  Future<void> _scheduleNextRetry() async {
    final token = ++_scheduleToken;
    _retryTimer?.cancel();
    _retryTimer = null;
    final nextRetryAt = await _dao.getNextRetryAt(
      maxAttempts: _config.maxAttempts,
    );
    if (_disposed || token != _scheduleToken || nextRetryAt == null) return;
    final delay = nextRetryAt.difference(_clock());
    _retryTimer = _timerFactory(
      delay.isNegative ? Duration.zero : delay,
      () {
        _retryTimer = null;
        if (!_disposed) unawaited(flush());
      },
    );
  }

  Future<void> dispose() async {
    _disposed = true;
    _scheduleToken++;
    _retryTimer?.cancel();
    _retryTimer = null;
    await _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
    await _events.close();
  }
}
