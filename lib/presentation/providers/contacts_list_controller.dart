import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error/app_exception.dart';
import '../../domain/entities/contact.dart';
import '../../domain/entities/contact_sort.dart';
import 'app_providers.dart';
import 'usecase_providers.dart';

class ContactsListState {
  const ContactsListState({
    this.contacts = const [],
    this.isInitialLoading = true,
    this.isLoadingMore = false,
    this.isSearchingRemote = false,
    this.hasMoreRemote = true,
    this.remoteSkip = 0,
    this.loadMoreError,
    this.error,
    this.query = '',
    this.sort = ContactSort.name,
    this.visibleCount = 20,
    this.notice,
    this.searchOffline = false,
  });

  final List<Contact> contacts;
  final bool isInitialLoading;
  final bool isLoadingMore;
  final bool isSearchingRemote;
  final bool hasMoreRemote;
  final int remoteSkip;
  final String? loadMoreError;
  final AppException? error;
  final String query;
  final ContactSort sort;
  final int visibleCount;
  final String? notice;
  final bool searchOffline;

  bool get isSearching => query.isNotEmpty;

  ContactsListState copyWith({
    List<Contact>? contacts,
    bool? isInitialLoading,
    bool? isLoadingMore,
    bool? isSearchingRemote,
    bool? hasMoreRemote,
    int? remoteSkip,
    String? loadMoreError,
    bool clearLoadMoreError = false,
    AppException? error,
    bool clearError = false,
    String? query,
    ContactSort? sort,
    int? visibleCount,
    String? notice,
    bool clearNotice = false,
    bool? searchOffline,
  }) {
    return ContactsListState(
      contacts: contacts ?? this.contacts,
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isSearchingRemote: isSearchingRemote ?? this.isSearchingRemote,
      hasMoreRemote: hasMoreRemote ?? this.hasMoreRemote,
      remoteSkip: remoteSkip ?? this.remoteSkip,
      loadMoreError: clearLoadMoreError
          ? null
          : (loadMoreError ?? this.loadMoreError),
      error: clearError ? null : (error ?? this.error),
      query: query ?? this.query,
      sort: sort ?? this.sort,
      visibleCount: visibleCount ?? this.visibleCount,
      notice: clearNotice ? null : (notice ?? this.notice),
      searchOffline: searchOffline ?? this.searchOffline,
    );
  }
}

class ContactsListController extends Notifier<ContactsListState> {
  StreamSubscription<List<Contact>>? _subscription;
  int _subscriptionToken = 0;
  int _remoteGeneration = 0;
  Timer? _debounceTimer;
  bool _disposed = false;
  bool _needsReconnectSync = false;
  int _allRemoteSkip = 0;
  bool _allHasMoreRemote = true;
  int _allVisibleCount = 20;

  @override
  ContactsListState build() {
    final pageSize = ref.read(pageSizeProvider);
    _allVisibleCount = pageSize;
    ref.onDispose(() {
      _disposed = true;
      _debounceTimer?.cancel();
      _subscription?.cancel();
    });
    ref.listen<AsyncValue<bool>>(connectivityStatusProvider, (previous, next) {
      final wasOffline = previous?.asData?.value == false;
      final isOnline = next.asData?.value == true;
      if (wasOffline && isOnline) _onBackOnline();
    });
    state = ContactsListState(visibleCount: pageSize);
    _subscribe();
    Future<void>.microtask(() {
      if (!_disposed) unawaited(_fetchFirstPageForScope(initial: true));
    });
    return state;
  }

  void _subscribe() {
    final token = ++_subscriptionToken;
    unawaited(_subscription?.cancel());
    final stream = ref.read(watchContactsProvider)(
      query: state.query,
      sort: state.sort,
      limit: state.visibleCount,
    );
    _subscription = stream.listen((rows) {
      if (_disposed || token != _subscriptionToken) return;
      _applyLocalRows(rows);
    });
  }

  void _applyLocalRows(List<Contact> rows) {
    if (_disposed) return;
    if (state.isInitialLoading && rows.isEmpty && state.query.isEmpty) return;
    if (rows.isNotEmpty && state.isInitialLoading) {
      state = state.copyWith(
        contacts: rows,
        isInitialLoading: false,
        clearError: true,
      );
      return;
    }
    if (rows.isNotEmpty && state.error != null) {
      state = state.copyWith(contacts: rows, clearError: true);
      return;
    }
    state = state.copyWith(contacts: rows);
  }

  bool _isCurrent(int generation, String query) {
    return !_disposed &&
        generation == _remoteGeneration &&
        state.query == query;
  }

  Future<void> _fetchFirstPageForScope({required bool initial}) async {
    final generation = ++_remoteGeneration;
    final pageSize = ref.read(pageSizeProvider);
    final query = state.query;
    try {
      final page = await ref.read(fetchContactsPageProvider)(
        limit: pageSize,
        skip: 0,
        query: query,
      );
      if (!_isCurrent(generation, query)) return;
      _needsReconnectSync = false;
      final int nextVisible;
      if (query.isEmpty) {
        nextVisible = initial
            ? pageSize
            : (state.visibleCount < pageSize ? pageSize : state.visibleCount);
        _allRemoteSkip = page.nextSkip;
        _allHasMoreRemote = page.hasMore;
        _allVisibleCount = nextVisible;
      } else {
        nextVisible = state.visibleCount;
      }
      state = state.copyWith(
        isInitialLoading: false,
        isLoadingMore: false,
        isSearchingRemote: false,
        hasMoreRemote: page.hasMore,
        remoteSkip: page.nextSkip,
        visibleCount: nextVisible,
        clearError: true,
        clearLoadMoreError: true,
        searchOffline: false,
      );
      final rows = await ref.read(getContactsProvider)(
        query: query,
        sort: state.sort,
        limit: nextVisible,
      );
      if (!_isCurrent(generation, query)) return;
      state = state.copyWith(contacts: rows, isInitialLoading: false);
    } on AppException catch (error) {
      if (!_isCurrent(generation, query)) return;
      final isNetwork = _isNetworkError(error);
      if (isNetwork) _needsReconnectSync = true;
      if (query.isEmpty && state.contacts.isEmpty) {
        state = state.copyWith(
          isInitialLoading: false,
          isSearchingRemote: false,
          isLoadingMore: false,
          error: error,
          hasMoreRemote: false,
        );
        return;
      }
      state = state.copyWith(
        isInitialLoading: false,
        isSearchingRemote: false,
        isLoadingMore: false,
        hasMoreRemote: false,
        searchOffline: query.isNotEmpty && isNetwork,
        loadMoreError: isNetwork ? null : error.message,
      );
    }
  }

  void retryInitial() {
    if (state.isInitialLoading) return;
    _needsReconnectSync = false;
    state = state.copyWith(
      isInitialLoading: true,
      isSearchingRemote: state.query.isNotEmpty,
      hasMoreRemote: true,
      remoteSkip: 0,
      isLoadingMore: false,
      clearError: true,
      clearLoadMoreError: true,
    );
    if (state.query.isEmpty) _subscribe();
    unawaited(_fetchFirstPageForScope(initial: true));
  }

  void onSearchChanged(String raw) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(ref.read(searchDebounceProvider), () {
      if (!_disposed) _applyQuery(raw.trim());
    });
  }

  void onSearchSubmitted(String raw) {
    _debounceTimer?.cancel();
    _applyQuery(raw.trim());
  }

  void clearSearch() {
    _debounceTimer?.cancel();
    _applyQuery('');
  }

  void _applyQuery(String value) {
    if (value == state.query || _disposed) return;
    final pageSize = ref.read(pageSizeProvider);
    _remoteGeneration++;
    if (state.query.isEmpty) {
      _allRemoteSkip = state.remoteSkip;
      _allHasMoreRemote = state.hasMoreRemote;
      _allVisibleCount = state.visibleCount;
    }
    if (value.isEmpty) {
      final skip = _allRemoteSkip;
      final hasMore = _allHasMoreRemote;
      final visible = _allVisibleCount;
      final shouldFetch = skip == 0 && hasMore;
      state = state.copyWith(
        query: '',
        visibleCount: visible,
        remoteSkip: skip,
        hasMoreRemote: hasMore,
        isLoadingMore: false,
        isSearchingRemote: shouldFetch,
        clearLoadMoreError: true,
        clearError: true,
        searchOffline: false,
      );
      _subscribe();
      if (shouldFetch) unawaited(_fetchFirstPageForScope(initial: false));
      return;
    }
    state = state.copyWith(
      query: value,
      visibleCount: pageSize,
      remoteSkip: 0,
      hasMoreRemote: true,
      contacts: const [],
      isLoadingMore: false,
      isSearchingRemote: true,
      clearLoadMoreError: true,
      clearError: true,
      searchOffline: false,
    );
    _subscribe();
    unawaited(_fetchFirstPageForScope(initial: false));
  }

  void setSort(ContactSort sort) {
    if (sort == state.sort || _disposed) return;
    state = state.copyWith(sort: sort);
    _subscribe();
  }

  Future<void> refresh() => _refreshRemote(showNotice: true);

  Future<void> _refreshRemote({required bool showNotice}) async {
    final generation = ++_remoteGeneration;
    final pageSize = ref.read(pageSizeProvider);
    final query = state.query;
    if (showNotice) {
      final syncNow = ref.read(syncNowProvider);
      unawaited(Future<void>.sync(() => syncNow()).catchError((Object _) {}));
    }
    try {
      final page = await ref.read(fetchContactsPageProvider)(
        limit: pageSize,
        skip: 0,
        query: query,
      );
      if (!_isCurrent(generation, query)) return;
      _needsReconnectSync = false;
      final nextVisible = state.visibleCount < pageSize
          ? pageSize
          : state.visibleCount;
      final visibleChanged = nextVisible != state.visibleCount;
      state = state.copyWith(
        hasMoreRemote: page.hasMore,
        remoteSkip: page.nextSkip,
        visibleCount: nextVisible,
        isLoadingMore: false,
        isSearchingRemote: false,
        clearLoadMoreError: true,
        clearError: true,
        searchOffline: false,
      );
      if (query.isEmpty) {
        _allRemoteSkip = page.nextSkip;
        _allHasMoreRemote = page.hasMore;
        _allVisibleCount = nextVisible;
      }
      if (visibleChanged) _subscribe();
      final rows = await ref.read(getContactsProvider)(
        query: query,
        sort: state.sort,
        limit: nextVisible,
      );
      if (!_isCurrent(generation, query)) return;
      state = state.copyWith(contacts: rows);
    } on AppException catch (error) {
      if (!_isCurrent(generation, query)) return;
      final isNetwork = _isNetworkError(error);
      if (isNetwork) _needsReconnectSync = true;
      if (query.isEmpty && state.contacts.isEmpty) {
        state = state.copyWith(
          isInitialLoading: false,
          isSearchingRemote: false,
          error: error,
          hasMoreRemote: false,
        );
        return;
      }
      state = state.copyWith(
        isSearchingRemote: false,
        searchOffline: query.isNotEmpty && isNetwork,
        notice: showNotice
            ? (isNetwork
                  ? 'You\'re offline. Showing saved contacts.'
                  : 'Couldn\'t refresh: ${error.message}')
            : null,
      );
    }
  }

  Future<void> loadMore() async {
    if (state.isInitialLoading || state.isLoadingMore || !state.hasMoreRemote) {
      return;
    }
    final pageSize = ref.read(pageSizeProvider);
    final generation = ++_remoteGeneration;
    final query = state.query;
    final skip = state.remoteSkip;
    final nextVisible = state.visibleCount + pageSize;
    state = state.copyWith(
      isLoadingMore: true,
      clearLoadMoreError: true,
      visibleCount: nextVisible,
    );
    if (query.isEmpty) _allVisibleCount = nextVisible;
    _subscribe();
    try {
      final page = await ref.read(fetchContactsPageProvider)(
        limit: pageSize,
        skip: skip,
        query: query,
      );
      if (!_isCurrent(generation, query)) return;
      _needsReconnectSync = false;
      state = state.copyWith(
        isLoadingMore: false,
        hasMoreRemote: page.hasMore,
        remoteSkip: page.nextSkip,
        clearLoadMoreError: true,
      );
      if (query.isEmpty) {
        _allRemoteSkip = page.nextSkip;
        _allHasMoreRemote = page.hasMore;
      }
    } on AppException catch (error) {
      if (!_isCurrent(generation, query)) return;
      final isNetwork = _isNetworkError(error);
      if (isNetwork) _needsReconnectSync = true;
      state = state.copyWith(
        isLoadingMore: false,
        hasMoreRemote: isNetwork,
        loadMoreError: isNetwork ? null : error.message,
      );
    }
  }

  void retryLoadMore() {
    if (state.isLoadingMore || state.loadMoreError == null) return;
    state = state.copyWith(clearLoadMoreError: true, hasMoreRemote: true);
    unawaited(loadMore());
  }

  void clearNotice() {
    if (state.notice != null) state = state.copyWith(clearNotice: true);
  }

  void _onBackOnline() {
    if (_disposed || state.isInitialLoading) return;
    if (state.error != null && state.contacts.isEmpty) {
      retryInitial();
      return;
    }
    if (_needsReconnectSync) {
      _needsReconnectSync = false;
      unawaited(_refreshRemote(showNotice: false));
    }
  }

  bool _isNetworkError(AppException error) {
    return error is NetworkException || error is RequestTimeoutException;
  }
}

final contactsListControllerProvider =
    NotifierProvider<ContactsListController, ContactsListState>(
      ContactsListController.new,
    );
