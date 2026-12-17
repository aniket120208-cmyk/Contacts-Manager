import 'package:contacts_manager/data/models/users_page_dto.dart';
import 'package:contacts_manager/domain/entities/contact_draft.dart';
import 'package:contacts_manager/domain/entities/contact_sort.dart';
import 'package:contacts_manager/domain/entities/pending_mutation.dart';
import 'package:contacts_manager/domain/entities/sync_status.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/orbit_harness.dart';
import '../helpers/test_fakes.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    registerFallbackValue(const ContactDraft());
  });

  Future<OrbitHarness> pumpLoadedList(
    WidgetTester tester, {
    bool online = true,
    UsersPageDto? page,
  }) async {
    final harness = await createOrbitHarness(online: online);
    when(() => harness.remote.fetchUsers(limit: 20, skip: 0)).thenAnswer(
      (_) async =>
          page ??
          usersPage(
            [
              contactDto(
                1,
                firstName: 'Emily',
                lastName: 'Johnson',
                email: 'emily.johnson@orbit.dev',
                phone: '+1 555-010-1001',
                city: 'Austin',
              ),
              contactDto(
                2,
                firstName: 'Michael',
                lastName: 'Williams',
                city: 'Boston',
              ),
            ],
            total: 2,
            limit: 20,
          ),
    );
    await harness.pump(tester);
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();
    return harness;
  }

  orbitTest('opens the detail screen and shows the full profile and sync card', (tester) async {
    await pumpLoadedList(tester);

    await tester.tap(find.byKey(const ValueKey('contactTile_1')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();

    expect(find.text('Contact'), findsOneWidget);
    expect(find.text('Emily Johnson'), findsOneWidget);
    expect(find.text('Engineer · Orbit Labs'), findsOneWidget);
    expect(find.text('REACH OUT'), findsOneWidget);
    expect(find.text('emily.johnson@orbit.dev'), findsOneWidget);
    expect(find.text('+1 555-010-1001'), findsOneWidget);
    expect(find.text('In sync'), findsOneWidget);
    expect(find.byKey(const ValueKey('detailSyncCard_1')), findsOneWidget);
    expect(find.byKey(const ValueKey('detailEditButton')), findsOneWidget);
    expect(find.byKey(const ValueKey('detailDeleteButton')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('detailBackButton')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();
    expect(find.text('Your orbit'), findsOneWidget);

    await unmountOrbitApp(tester);
  });

  orbitTest('delete asks for confirmation, cancels safely and removes the row optimistically', (tester) async {
    final harness = await pumpLoadedList(tester);

    await tester.tap(find.byKey(const ValueKey('contactTile_1')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('detailDeleteButton')));
    await tester.pumpAndSettle();
    expect(find.text('Delete Emily Johnson?'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('cancelDeleteButton')));
    await tester.pumpAndSettle();
    expect(find.text('Delete Emily Johnson?'), findsNothing);
    expect(find.text('Emily Johnson'), findsOneWidget);
    expect(await harness.db.contactDao.getContactRow('1'), isNotNull);

    await tester.tap(find.byKey(const ValueKey('detailDeleteButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirmDeleteButton')));
    await pumpTurns(tester, 16);
    await tester.pumpAndSettle();

    expect(find.text('Your orbit'), findsOneWidget);
    expect(find.byKey(const ValueKey('contactTile_1')), findsNothing);
    expect(find.byKey(const ValueKey('contactTile_2')), findsOneWidget);
    expect(find.text('Emily Johnson deleted'), findsOneWidget);
    final row = await (harness.db.select(
      harness.db.contacts,
    )..where((t) => t.id.equals('1'))).getSingleOrNull();
    expect(row, isNotNull);
    expect(row!.isDeleted, isTrue);
    final queue = await harness.db.select(harness.db.pendingMutations).get();
    expect(queue, hasLength(1));
    expect(queue.first.contactId, '1');
    verifyNever(() => harness.remote.deleteUser(any()));
    await unmountOrbitApp(tester);
  });

  orbitTest('editing prefills the form, validates and saves changes back to the profile', (tester) async {
    final harness = await pumpLoadedList(tester);

    await tester.tap(find.byKey(const ValueKey('contactTile_1')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('detailEditButton')));
    await pumpTurns(tester, 16);
    await tester.pumpAndSettle();

    expect(find.text('Edit contact'), findsOneWidget);
    TextEditingController controllerOf(String key) => tester
        .widget<TextFormField>(find.byKey(ValueKey(key)))
        .controller!;
    expect(controllerOf('firstNameField').text, 'Emily');
    expect(controllerOf('lastNameField').text, 'Johnson');
    expect(controllerOf('emailField').text, 'emily.johnson@orbit.dev');
    expect(controllerOf('phoneField').text, '+1 555-010-1001');
    expect(controllerOf('cityField').text, 'Austin');

    await tester.enterText(find.byKey(const ValueKey('emailField')), 'bad-email');
    await tester.tap(find.byKey(const ValueKey('saveContactButton')));
    await tester.pump();
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(controllerOf('emailField').text, 'bad-email');

    await tester.enterText(
      find.byKey(const ValueKey('emailField')),
      'emily.stone@orbit.dev',
    );
    await tester.enterText(find.byKey(const ValueKey('cityField')), 'Seattle');
    await tester.pump();
    expect(find.text('Enter a valid email address'), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('saveContactButton')));
    await tester.tap(find.byKey(const ValueKey('saveContactButton')));
    await pumpTurns(tester, 16);
    await tester.pumpAndSettle();

    expect(find.text('Contact'), findsOneWidget);
    expect(find.text('emily.stone@orbit.dev'), findsOneWidget);
    expect(find.text('Waiting to sync'), findsOneWidget);
    expect(find.text('Changes saved. Syncing now.'), findsOneWidget);
    final stored = await harness.db.contactDao.getContactRow('1');
    expect(stored!.email, 'emily.stone@orbit.dev');
    expect(stored.city, 'Seattle');
    expect(stored.syncStatus, ContactSyncStatus.pending);
    await unmountOrbitApp(tester);
  });

  orbitTest('create form shows inline errors, guards against double taps and saves once', (tester) async {
    final harness = await pumpLoadedList(
      tester,
      page: usersPage(const [], total: 0, limit: 20),
    );
    expect(find.byKey(const ValueKey('contactsEmptyState')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('addContactFab')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();
    expect(find.text('New contact'), findsOneWidget);
    expect(find.text('Who\'s joining your orbit?'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('saveContactButton')));
    await tester.pump();
    expect(find.text('First name is required'), findsOneWidget);
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Phone number is required'), findsOneWidget);
    expect(
      await harness.db.contactDao.getVisibleRows(
        query: '',
        sort: ContactSort.name,
        limit: 10,
      ),
      isEmpty,
    );

    await tester.enterText(find.byKey(const ValueKey('firstNameField')), 'Ada');
    await tester.enterText(find.byKey(const ValueKey('lastNameField')), 'Lovelace');
    await tester.enterText(find.byKey(const ValueKey('emailField')), 'ada@');
    await tester.enterText(find.byKey(const ValueKey('phoneField')), '123');
    await tester.pump();
    expect(find.text('First name is required'), findsNothing);
    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Enter a valid phone number (7–15 digits)'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('emailField')), 'ada@orbit.dev');
    await tester.enterText(find.byKey(const ValueKey('phoneField')), '+44 20 7946 0958');
    await tester.enterText(find.byKey(const ValueKey('companyField')), 'Analytical Engines');
    await tester.pump();
    expect(find.text('Enter a valid email address'), findsNothing);
    expect(find.text('Enter a valid phone number (7–15 digits)'), findsNothing);

    final save = find.byKey(const ValueKey('saveContactButton'));
    await tester.tap(save);
    await tester.tap(save, warnIfMissed: false);
    await pumpTurns(tester, 18);
    await tester.pumpAndSettle();

    expect(find.text('Your orbit'), findsOneWidget);
    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.text('ada@orbit.dev'), findsOneWidget);
    expect(find.text('Ada Lovelace added to your orbit.'), findsOneWidget);
    final rows = await harness.db.contactDao.getVisibleRows(
      query: '',
      sort: ContactSort.name,
      limit: 10,
    );
    expect(rows, hasLength(1));
    expect(rows.first.firstName, 'Ada');
    expect(rows.first.remoteId, isNull);
    final queue = await harness.db.select(harness.db.pendingMutations).get();
    expect(queue, hasLength(1));
    expect(queue.first.type, MutationType.create);
    verifyNever(() => harness.remote.createUser(any()));
    await unmountOrbitApp(tester);
  });

  orbitTest('creating a contact while offline saves locally and explains that it will sync later', (tester) async {
    final harness = await pumpLoadedList(tester, online: false);
    expect(find.byKey(const ValueKey('offlineBanner')), findsOneWidget);
    expect(find.text('Emily Johnson'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('addContactFab')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('firstNameField')), 'Grace');
    await tester.enterText(find.byKey(const ValueKey('lastNameField')), 'Hopper');
    await tester.enterText(find.byKey(const ValueKey('emailField')), 'grace.hopper@orbit.dev');
    await tester.enterText(find.byKey(const ValueKey('phoneField')), '+1 555 010 2002');
    await tester.tap(find.byKey(const ValueKey('saveContactButton')));
    await pumpTurns(tester, 18);
    await tester.pumpAndSettle();

    expect(find.text('Your orbit'), findsOneWidget);
    expect(find.text('Grace Hopper'), findsOneWidget);
    expect(
      find.text('Grace Hopper saved offline. They\'ll sync when you reconnect.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('offlineBanner')), findsOneWidget);
    verifyNever(() => harness.remote.createUser(any()));
    await unmountOrbitApp(tester);
  });

}
