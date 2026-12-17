import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../presentation/screens/contact_detail_screen.dart';
import '../presentation/screens/contact_form_screen.dart';
import '../presentation/screens/contacts_list_screen.dart';
import '../presentation/screens/sync_center_screen.dart';
import 'app_keys.dart';

Page<void> _fadeThroughPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 240),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.035),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

Page<void> _sharedAxisPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 380),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.06, 0.02),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

GoRouter createAppRouter() {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        pageBuilder: (context, state) =>
            _fadeThroughPage(state, const ContactsListScreen()),
      ),
      GoRoute(
        path: '/contacts/new',
        pageBuilder: (context, state) =>
            _fadeThroughPage(state, const ContactFormScreen()),
      ),
      GoRoute(
        path: '/contacts/:id/edit',
        pageBuilder: (context, state) => _fadeThroughPage(
          state,
          ContactFormScreen(contactId: state.pathParameters['id']),
        ),
      ),
      GoRoute(
        path: '/contacts/:id',
        pageBuilder: (context, state) => _sharedAxisPage(
          state,
          ContactDetailScreen(contactId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/sync',
        pageBuilder: (context, state) =>
            _fadeThroughPage(state, const SyncCenterScreen()),
      ),
    ],
  );
}
