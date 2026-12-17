import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error/app_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_snack_bar.dart';
import '../../core/widgets/orbit_backdrop.dart';
import '../../core/widgets/orbit_logo.dart';
import '../../core/widgets/pulse_skeleton.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/staggered_entrance.dart';
import '../../domain/entities/contact_sort.dart';
import '../providers/app_providers.dart';
import '../providers/contacts_list_controller.dart';
import '../providers/sync_queue_provider.dart';
import '../widgets/contact_tile.dart';
import '../widgets/sync_badge.dart';
import '../widgets/theme_mode_button.dart';

class ContactsListScreen extends ConsumerStatefulWidget {
  const ContactsListScreen({super.key});

  @override
  ConsumerState<ContactsListScreen> createState() => _ContactsListScreenState();
}

class _ContactsListScreenState extends ConsumerState<ContactsListScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _searchController.addListener(_onSearchTextChanged);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController
      ..removeListener(_onSearchTextChanged)
      ..dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _onSearchTextChanged() {
    if (mounted) setState(() {});
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 480) {
      ref.read(contactsListControllerProvider.notifier).loadMore();
    }
  }

  void _clearSearch() {
    _searchController.clear();
    _searchFocus.unfocus();
    ref.read(contactsListControllerProvider.notifier).clearSearch();
  }

  String _subtitle(ContactsListState state) {
    if (state.isSearching) {
      if (state.isSearchingRemote) return 'Searching the whole directory…';
      final count = state.contacts.length;
      final plus = state.hasMoreRemote ? '+' : '';
      final noun = count == 1 && !state.hasMoreRemote ? 'match' : 'matches';
      return '$count$plus $noun for “${state.query}”';
    }
    if (state.isInitialLoading) return 'Waking up your people…';
    if (state.contacts.isEmpty) return 'Your people, always in sync.';
    final count = state.contacts.length;
    final more = state.hasMoreRemote ? ' · scroll to load more' : '';
    return '$count ${count == 1 ? 'contact' : 'contacts'} in view$more';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(contactsListControllerProvider);
    final controller = ref.read(contactsListControllerProvider.notifier);
    final palette = context.palette;
    final queue = ref.watch(syncQueueProvider).asData?.value ?? const [];
    final online = ref.watch(connectivityStatusProvider).asData?.value ?? true;
    final failedCount = queue.where((item) => item.isFailed).length;
    final hasBlockingError = state.contacts.isEmpty && state.error != null;
    final showOfflineBanner = !online && !hasBlockingError;
    final showFailedBanner = failedCount > 0;

    ref.listen<ContactsListState>(contactsListControllerProvider, (previous, next) {
      final notice = next.notice;
      if (notice != null && notice != previous?.notice) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          AppSnackBar.show(
            context,
            message: notice,
            icon: Icons.wifi_off_rounded,
          );
          ref.read(contactsListControllerProvider.notifier).clearNotice();
        });
      }
    });

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('addContactFab'),
        onPressed: () => context.push('/contacts/new'),
        backgroundColor: palette.brand,
        foregroundColor: context.colors.onPrimary,
        elevation: 5,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add contact'),
      ),
      body: OrbitBackdrop(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: palette.brand,
            backgroundColor: palette.surface,
            onRefresh: controller.refresh,
            child: CustomScrollView(
              key: const ValueKey('contactsScrollView'),
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(
                  child: _Header(
                    state: state,
                    searchController: _searchController,
                    searchFocus: _searchFocus,
                    subtitle: _subtitle(state),
                    showOfflineBanner: showOfflineBanner,
                    failedCount: showFailedBanner ? failedCount : 0,
                    onSearchChanged: controller.onSearchChanged,
                    onSearchSubmitted: controller.onSearchSubmitted,
                    onClearSearch: _clearSearch,
                    onSortChanged: controller.setSort,
                    onReviewQueue: () => context.push('/sync'),
                  ),
                ),
                if (state.isInitialLoading)
                  const SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverToBoxAdapter(child: _LoadingList()),
                  )
                else if (state.contacts.isEmpty)
                  SliverToBoxAdapter(
                    child: _EmptyState(
                      state: state,
                      onRetry: controller.retryInitial,
                      onClearSearch: _clearSearch,
                      onAddContact: () => context.push('/contacts/new'),
                    ),
                  )
                else ...[
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList.builder(
                      itemCount: state.contacts.length,
                      itemBuilder: (context, index) {
                        final contact = state.contacts[index];
                        return ContactTile(
                          key: ValueKey(contact.id),
                          contact: contact,
                          index: index,
                          onTap: () => context.push('/contacts/${contact.id}'),
                        );
                      },
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 118),
                      child: _Footer(
                        state: state,
                        onLoadMore: controller.loadMore,
                        onRetryLoadMore: controller.retryLoadMore,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.state,
    required this.searchController,
    required this.searchFocus,
    required this.subtitle,
    required this.showOfflineBanner,
    required this.failedCount,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
    required this.onClearSearch,
    required this.onSortChanged,
    required this.onReviewQueue,
  });

  final ContactsListState state;
  final TextEditingController searchController;
  final FocusNode searchFocus;
  final String subtitle;
  final bool showOfflineBanner;
  final int failedCount;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSearchSubmitted;
  final VoidCallback onClearSearch;
  final ValueChanged<ContactSort> onSortChanged;
  final VoidCallback onReviewQueue;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = context.texts;
    final hasText = searchController.text.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: OrbitWordmark(markSize: 42),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Flexible(child: SyncBadge()),
              const SizedBox(width: 8),
              const ThemeModeButton(),
            ],
          ),
          const SizedBox(height: 24),
          StaggeredEntrance(
            index: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.isSearching ? 'Search results' : 'Your orbit',
                  style: texts.headlineMedium?.copyWith(
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 5),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    subtitle,
                    key: ValueKey(subtitle),
                    style: texts.bodyMedium?.copyWith(color: palette.muted),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          StaggeredEntrance(
            index: 1,
            child: Container(
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: palette.border),
                boxShadow: [
                  BoxShadow(
                    color: palette.shadow,
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: TextField(
                key: const ValueKey('searchField'),
                controller: searchController,
                focusNode: searchFocus,
                onChanged: onSearchChanged,
                onSubmitted: onSearchSubmitted,
                textInputAction: TextInputAction.search,
                style: texts.bodyLarge?.copyWith(fontSize: 15.5),
                decoration: InputDecoration(
                  hintText: 'Search by name or email',
                  hintMaxLines: 1,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  errorBorder: InputBorder.none,
                  focusedErrorBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 15),
                  prefixIcon: Icon(Icons.search_rounded, color: palette.brand),
                  suffixIconConstraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  suffixIcon: hasText || state.isSearchingRemote
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (state.isSearchingRemote)
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 6),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.1,
                                  ),
                                ),
                              ),
                            if (hasText)
                              IconButton(
                                key: const ValueKey('clearSearchButton'),
                                tooltip: 'Clear search',
                                onPressed: onClearSearch,
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 20,
                                  color: palette.muted,
                                ),
                              )
                            else
                              const SizedBox(width: 8),
                          ],
                        )
                      : null,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          StaggeredEntrance(
            index: 2,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: Text(
                    'SORT',
                    style: texts.labelSmall?.copyWith(
                      letterSpacing: 1.4,
                      color: palette.muted,
                    ),
                  ),
                ),
                _SortChip(
                  label: 'Name',
                  icon: Icons.sort_by_alpha_rounded,
                  selected: state.sort == ContactSort.name,
                  onTap: () => onSortChanged(ContactSort.name),
                ),
                _SortChip(
                  label: 'City',
                  icon: Icons.location_city_rounded,
                  selected: state.sort == ContactSort.city,
                  onTap: () => onSortChanged(ContactSort.city),
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Column(
              children: [
                if (showOfflineBanner)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: _InfoBanner(
                      key: const ValueKey('offlineBanner'),
                      icon: Icons.cloud_off_rounded,
                      tone: palette.warning,
                      background: palette.warningSoft,
                      title: 'You\'re offline',
                      message:
                          'Showing saved contacts. Changes will sync when you\'re back online.',
                    ),
                  ),
                if (failedCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: _InfoBanner(
                      key: const ValueKey('failedBanner'),
                      icon: Icons.sync_problem_rounded,
                      tone: palette.danger,
                      background: palette.dangerSoft,
                      title:
                          '$failedCount ${failedCount == 1 ? 'change' : 'changes'} couldn\'t sync',
                      message: 'Retry them from the sync centre.',
                      actionLabel: 'Review',
                      onAction: onReviewQueue,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  const _SortChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      selected: selected,
      button: true,
      child: ChoiceChip(
        key: ValueKey('sortChip_$label'),
        selected: selected,
        onSelected: (_) => onTap(),
        avatar: Icon(
          icon,
          size: 16,
          color: selected ? palette.brand : palette.muted,
        ),
        label: Text(label),
        labelStyle: context.texts.labelMedium?.copyWith(
          color: selected ? palette.brand : palette.ink,
          fontWeight: FontWeight.w700,
        ),
        backgroundColor: palette.surface,
        selectedColor: palette.brandSoft,
        side: BorderSide(
          color: selected ? palette.brand.withValues(alpha: 0.4) : palette.border,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({
    super.key,
    required this.icon,
    required this.tone,
    required this.background,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final Color tone;
  final Color background;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = context.texts;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: tone),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: texts.titleSmall?.copyWith(
                    color: palette.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: texts.bodySmall?.copyWith(
                    color: palette.muted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: tone,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(44, 40),
              ),
              child: Text(
                actionLabel!,
                style: TextStyle(
                  fontFamily: 'PlusJakartaSans',
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: tone,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) {
    return PulseSkeleton(
      child: Column(
        key: const ValueKey('contactsLoadingSkeleton'),
        children: [
          for (var i = 0; i < 6; i++)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: ContactSkeletonTile(),
            ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.state,
    required this.onRetry,
    required this.onClearSearch,
    required this.onAddContact,
  });

  final ContactsListState state;
  final VoidCallback onRetry;
  final VoidCallback onClearSearch;
  final VoidCallback onAddContact;

  @override
  Widget build(BuildContext context) {
    final error = state.error;
    if (error != null && state.query.isEmpty) {
      final isNetwork =
          error is NetworkException || error is RequestTimeoutException;
      return StateView(
        key: const ValueKey('contactsErrorState'),
        icon: isNetwork ? Icons.wifi_off_rounded : Icons.cloud_off_rounded,
        tone: AppColors.rose,
        title: isNetwork ? 'You\'re off the grid' : 'Something went sideways',
        message: isNetwork
            ? 'We couldn\'t reach Orbit. Connect to the internet to load your contacts — anything you add offline will be waiting here.'
            : error.message,
        primaryLabel: 'Try again',
        onPrimary: onRetry,
      );
    }
    if (state.query.isNotEmpty) {
      if (state.searchOffline) {
        return StateView(
          key: const ValueKey('searchOfflineEmptyState'),
          icon: Icons.wifi_off_rounded,
          tone: AppColors.amber,
          title: 'No saved matches',
          message:
              'You\'re offline and nothing on this device matches “${state.query}”. Connect to search the full directory.',
          primaryLabel: 'Clear search',
          primaryIcon: Icons.close_rounded,
          onPrimary: onClearSearch,
        );
      }
      if (state.loadMoreError != null) {
        return StateView(
          key: const ValueKey('searchErrorState'),
          icon: Icons.cloud_off_rounded,
          tone: AppColors.rose,
          title: 'Search hiccup',
          message: state.loadMoreError!,
          primaryLabel: 'Try again',
          onPrimary: onRetry,
          secondaryLabel: 'Clear search',
          secondaryIcon: Icons.close_rounded,
          onSecondary: onClearSearch,
        );
      }
      return StateView(
        key: const ValueKey('searchEmptyState'),
        icon: Icons.search_off_rounded,
        tone: AppColors.indigoBright,
        title: 'No matches found',
        message:
            'Nothing in your orbit matches “${state.query}”. Try a different name or email.',
        primaryLabel: 'Clear search',
        primaryIcon: Icons.close_rounded,
        onPrimary: onClearSearch,
      );
    }
    return StateView(
      key: const ValueKey('contactsEmptyState'),
      icon: Icons.person_add_alt_1_rounded,
      tone: AppColors.teal,
      title: 'Your orbit is empty',
      message:
          'Add your first contact. It saves instantly on this device and syncs when you\'re online.',
      primaryLabel: 'Add your first contact',
      primaryIcon: Icons.add_rounded,
      onPrimary: onAddContact,
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.state,
    required this.onLoadMore,
    required this.onRetryLoadMore,
  });

  final ContactsListState state;
  final Future<void> Function() onLoadMore;
  final VoidCallback onRetryLoadMore;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final texts = context.texts;
    if (state.isLoadingMore) {
      return Padding(
        key: const ValueKey('loadingMoreFooter'),
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                'Loading more contacts…',
                style: texts.bodySmall?.copyWith(color: palette.muted),
              ),
            ),
          ],
        ),
      );
    }
    if (state.loadMoreError != null) {
      return Container(
        key: const ValueKey('loadMoreErrorFooter'),
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
        decoration: BoxDecoration(
          color: palette.dangerSoft,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline_rounded, size: 19, color: palette.danger),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Couldn\'t load more: ${state.loadMoreError}',
                    style: texts.bodySmall?.copyWith(color: palette.ink),
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: const ValueKey('retryLoadMoreButton'),
                onPressed: onRetryLoadMore,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
              ),
            ),
          ],
        ),
      );
    }
    if (state.searchOffline) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 15,
              color: palette.muted.withValues(alpha: 0.85),
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                'Offline results — saved contacts only.',
                style: texts.bodySmall?.copyWith(color: palette.muted),
              ),
            ),
          ],
        ),
      );
    }
    if (state.hasMoreRemote) {
      return Center(
        child: TextButton.icon(
          key: const ValueKey('loadMoreButton'),
          onPressed: () => onLoadMore(),
          icon: const Icon(Icons.expand_more_rounded, size: 20),
          label: const Text('Load more contacts'),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        key: const ValueKey('endOfOrbitFooter'),
        children: [
          Expanded(child: Divider(color: palette.border)),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'You\'re all caught up',
                textAlign: TextAlign.center,
                style: texts.bodySmall?.copyWith(color: palette.muted),
              ),
            ),
          ),
          Expanded(child: Divider(color: palette.border)),
        ],
      ),
    );
  }
}
