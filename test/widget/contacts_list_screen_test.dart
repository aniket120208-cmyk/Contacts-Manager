import 'dart:async';

import 'package:contacts_manager/core/error/app_exception.dart';
import 'package:contacts_manager/data/models/contact_dto.dart';
import 'package:contacts_manager/data/models/users_page_dto.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/orbit_harness.dart';
import '../helpers/test_fakes.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  orbitTest('shows a skeleton, renders the first page and paginates to the end', (tester) async {
    final harness = await createOrbitHarness();
    final firstPage = Completer<UsersPageDto>();
    final secondPage = Completer<UsersPageDto>();
    when(
      () => harness.remote.fetchUsers(limit: 20, skip: 0),
    ).thenAnswer((_) => firstPage.future);
    when(
      () => harness.remote.fetchUsers(limit: 20, skip: 20),
    ).thenAnswer((_) => secondPage.future);

    await harness.pump(tester);
    await tester.pump();

    expect(find.byKey(const ValueKey('contactsLoadingSkeleton')), findsOneWidget);
    expect(find.text('Your orbit'), findsOneWidget);
    expect(find.byKey(const ValueKey('contactTile_1')), findsNothing);

    firstPage.complete(
      usersPage(contactDtos(1, 20), total: 25, skip: 0, limit: 20),
    );
    await pumpTurns(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('contactsLoadingSkeleton')), findsNothing);
    expect(find.byKey(const ValueKey('contactTile_1')), findsOneWidget);
    expect(find.text('First1 Last1'), findsOneWidget);
    expect(find.textContaining('20 contacts in view'), findsOneWidget);
    expect(find.text('Synced'), findsOneWidget);
    verify(() => harness.remote.fetchUsers(limit: 20, skip: 0)).called(1);

    await tester.drag(
      find.byKey(const ValueKey('contactsScrollView')),
      const Offset(0, -4000),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    verify(() => harness.remote.fetchUsers(limit: 20, skip: 20)).called(1);

    secondPage.complete(
      usersPage(contactDtos(21, 5), total: 25, skip: 20, limit: 20),
    );
    await pumpTurns(tester);
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const ValueKey('contactsScrollView')),
      const Offset(0, -6000),
    );
    await pumpTurns(tester);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('endOfOrbitFooter')), findsOneWidget);
    expect(find.text('You\'re all caught up'), findsOneWidget);
    verifyNever(() => harness.remote.fetchUsers(limit: 20, skip: 40));
    await unmountOrbitApp(tester);
  });

  orbitTest('shows the error state on a failed first load and retries successfully', (tester) async {
    final harness = await createOrbitHarness();
    var calls = 0;
    when(() => harness.remote.fetchUsers(limit: 20, skip: 0)).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw const NetworkException();
      return usersPage(
        [contactDto(1, firstName: 'Emily', lastName: 'Johnson')],
        total: 1,
        limit: 20,
      );
    });

    await harness.pump(tester);
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('contactsErrorState')), findsOneWidget);
    expect(find.text('You\'re off the grid'), findsOneWidget);
    expect(find.byKey(const ValueKey('offlineBanner')), findsNothing);
    expect(find.byKey(const ValueKey('addContactFab')), findsOneWidget);

    final retryButton = find.text('Try again');
    await tester.ensureVisible(retryButton);
    await tester.pumpAndSettle();
    await tester.tap(retryButton);
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('contactsErrorState')), findsNothing);
    expect(find.text('Emily Johnson'), findsOneWidget);
    verify(() => harness.remote.fetchUsers(limit: 20, skip: 0)).called(2);
    await unmountOrbitApp(tester);
  });

  orbitTest('first launch offline shows an offline empty state and auto-loads on reconnect', (tester) async {
    final harness = await createOrbitHarness(online: false);
    var calls = 0;
    when(() => harness.remote.fetchUsers(limit: 20, skip: 0)).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw const NetworkException();
      return usersPage(
        [contactDto(1, firstName: 'Grace', lastName: 'Hopper')],
        total: 1,
        limit: 20,
      );
    });

    await harness.pump(tester);
    await pumpTurns(tester, 16);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('contactsErrorState')), findsOneWidget);
    expect(find.text('You\'re off the grid'), findsOneWidget);
    expect(find.textContaining('Connect to the internet'), findsOneWidget);
    expect(find.byKey(const ValueKey('offlineBanner')), findsNothing);

    harness.connectivity.setOnline(true);
    await pumpTurns(tester, 16);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('contactsErrorState')), findsNothing);
    expect(find.text('Grace Hopper'), findsOneWidget);
    verify(() => harness.remote.fetchUsers(limit: 20, skip: 0)).called(2);
    await unmountOrbitApp(tester);
  });

  orbitTest('offline banner appears when connectivity drops and disappears when it returns', (tester) async {
    final harness = await createOrbitHarness();
    when(() => harness.remote.fetchUsers(limit: 20, skip: 0)).thenAnswer(
      (_) async => usersPage(
        [contactDto(1, firstName: 'Emily', lastName: 'Johnson')],
        total: 1,
        limit: 20,
      ),
    );

    await harness.pump(tester);
    await pumpTurns(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('offlineBanner')), findsNothing);

    harness.connectivity.setOnline(false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('offlineBanner')), findsOneWidget);
    expect(find.text('You\'re offline'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Emily Johnson'), findsOneWidget);

    harness.connectivity.setOnline(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('offlineBanner')), findsNothing);
    expect(find.text('Synced'), findsOneWidget);
    await unmountOrbitApp(tester);
  });

  orbitTest('search is debounced, hits remote search and clears back to the full list', (tester) async {
    final harness = await createOrbitHarness();
    when(() => harness.remote.fetchUsers(limit: 20, skip: 0)).thenAnswer(
      (_) async => usersPage(
        [
          contactDto(1, firstName: 'Emily', lastName: 'Johnson'),
          contactDto(2, firstName: 'Michael', lastName: 'Williams'),
        ],
        total: 2,
        limit: 20,
      ),
    );
    when(
      () => harness.remote.searchUsers(
        query: any(named: 'query'),
        limit: any(named: 'limit'),
        skip: any(named: 'skip'),
      ),
    ).thenAnswer((invocation) async {
      final limit = invocation.namedArguments[#limit] as int;
      final skip = invocation.namedArguments[#skip] as int;
      return usersPage(
        [
          contactDto(
            3,
            firstName: 'Emilia',
            lastName: 'Stone',
            email: 'emilia.stone@orbit.dev',
          ),
        ],
        total: 1,
        skip: skip,
        limit: limit,
      );
    });

    await harness.pump(tester);
    await pumpTurns(tester);
    await tester.pumpAndSettle();
    expect(find.text('Emily Johnson'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('searchField')), 'em');
    await tester.pump(const Duration(milliseconds: 100));
    verifyNever(
      () => harness.remote.searchUsers(
        query: any(named: 'query'),
        limit: any(named: 'limit'),
        skip: any(named: 'skip'),
      ),
    );

    await tester.pump(const Duration(milliseconds: 300));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();

    verify(() => harness.remote.searchUsers(query: 'em', limit: 20, skip: 0)).called(1);
    expect(find.text('Search results'), findsOneWidget);
    expect(find.text('Emilia Stone'), findsOneWidget);
    expect(find.text('Emily Johnson'), findsOneWidget);
    expect(find.textContaining('matches for “em”'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('clearSearchButton')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();

    expect(find.text('Your orbit'), findsOneWidget);
    expect(find.text('Emily Johnson'), findsOneWidget);
    expect(find.text('Michael Williams'), findsOneWidget);
    expect(find.byKey(const ValueKey('clearSearchButton')), findsNothing);
    await unmountOrbitApp(tester);
  });

  orbitTest('handles missing fields and very long names gracefully', (tester) async {
    final harness = await createOrbitHarness();
    when(() => harness.remote.fetchUsers(limit: 20, skip: 0)).thenAnswer(
      (_) async => usersPage(
        [
          const ContactDto(id: 50),
          contactDto(
            51,
            firstName: 'Maximiliana-Éloïse',
            lastName: 'von Österreich-Zürich 🌟 & Sons International Holdings',
            email: 'maximiliana.eloise.von.osterreich.zurich@very-long-orbit-domain.example.dev',
            phone: '+44 (0)20 7946 0958 extension 12345',
          ),
        ],
        total: 2,
        limit: 20,
      ),
    );

    await harness.pump(tester);
    await pumpTurns(tester);
    await tester.pumpAndSettle();

    expect(find.text('Unnamed contact'), findsOneWidget);
    expect(find.text('No contact details yet'), findsOneWidget);
    expect(
      find.text('Maximiliana-Éloïse von Österreich-Zürich 🌟 & Sons International Holdings'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('contactTile_50')));
    await pumpTurns(tester);
    await tester.pumpAndSettle();

    expect(find.text('Contact'), findsOneWidget);
    expect(find.text('Unnamed contact'), findsOneWidget);
    expect(find.text('REACH OUT'), findsNothing);
    expect(find.text('Saved on this device'), findsNothing);
    expect(find.text('Synced with the DummyJSON directory'), findsOneWidget);
    await unmountOrbitApp(tester);
  });
}
