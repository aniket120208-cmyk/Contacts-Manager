import 'package:contacts_manager/data/models/contact_dto.dart';
import 'package:contacts_manager/data/models/users_page_dto.dart';
import 'package:contacts_manager/domain/entities/pending_mutation.dart';
import 'package:contacts_manager/domain/entities/sync_queue_item.dart';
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

  Future<OrbitHarness> pumpHome(
    WidgetTester tester, {
    bool online = true,
    List<SyncQueueItem> queue = const [],
    UsersPageDto? page,
  }) async {
    final harness = await createOrbitHarness(online: online, queue: queue);
    when(() => harness.remote.fetchUsers(limit: 20, skip: 0)).thenAnswer(
      (_) async =>
          page ??
          usersPage(
            [contactDto(1, firstName: 'Emily', lastName: 'Johnson')],
            total: 1,
            limit: 20,
          ),
    );
    await harness.pump(tester);
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();
    return harness;
  }

  orbitTest('sync centre lists queued mutations, retries one item and flushes on demand', (tester) async {
    final harness = await pumpHome(
      tester,
      queue: [
        queueItem(
          id: 1,
          contactName: 'Emily Johnson',
          type: MutationType.update,
          status: MutationStatus.failed,
          attempts: 4,
          lastError: 'Server rejected the update.',
        ),
        queueItem(
          id: 2,
          contactName: 'Ada Lovelace',
          type: MutationType.create,
          status: MutationStatus.pending,
          attempts: 0,
        ),
      ],
    );

    expect(find.text('1 failed'), findsOneWidget);
    expect(find.byKey(const ValueKey('failedBanner')), findsOneWidget);
    expect(find.text('1 change couldn\'t sync'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('syncBadge')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();

    expect(find.text('Sync centre'), findsOneWidget);
    expect(find.text('1 change needs attention'), findsOneWidget);
    expect(find.text('1 failed'), findsOneWidget);
    expect(find.text('1 pending'), findsOneWidget);
    expect(find.byKey(const ValueKey('queueItem_1')), findsOneWidget);
    expect(find.text('Update details'), findsOneWidget);
    expect(find.text('Server rejected the update.'), findsOneWidget);
    expect(find.text('Attempt 4 of 4'), findsOneWidget);
    expect(find.text('Automatic retries exhausted — retry manually.'), findsOneWidget);
    expect(find.byKey(const ValueKey('retryAllButton')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('syncNowButton')));
    await pumpTurns(tester, 6);
    expect(harness.syncRepository.flushCalls, 1);

    final retryOne = find.byKey(const ValueKey('retryMutation_1'));
    await tester.ensureVisible(retryOne);
    await tester.pumpAndSettle();
    await tester.tap(retryOne);
    await pumpTurns(tester, 10);
    await tester.pumpAndSettle();

    expect(harness.syncRepository.retriedIds, [1]);
    expect(find.byKey(const ValueKey('queueItem_1')), findsNothing);
    expect(find.byKey(const ValueKey('retryAllButton')), findsNothing);
    expect(find.text('1 change on the way'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await pumpTurns(tester, 8);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('queueItem_2')), findsOneWidget);
    expect(find.text('Create contact'), findsOneWidget);
    expect(find.text('No failed attempts yet'), findsOneWidget);
    await unmountOrbitApp(tester);
  });

  orbitTest('retry all clears failed items and reveals the caught up state', (tester) async {
    final harness = await pumpHome(
      tester,
      queue: [
        queueItem(
          id: 1,
          contactName: 'Emily Johnson',
          status: MutationStatus.failed,
          attempts: 2,
          lastError: 'Temporary outage.',
        ),
        queueItem(
          id: 2,
          contactName: 'Ada Lovelace',
          type: MutationType.create,
          status: MutationStatus.failed,
          attempts: 4,
          lastError: 'Validation failed.',
        ),
      ],
    );

    await tester.tap(find.byKey(const ValueKey('syncBadge')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();

    expect(find.text('2 changes need attention'), findsOneWidget);
    expect(find.text('2 failed'), findsOneWidget);
    expect(find.text('Attempt 2 of 4'), findsOneWidget);
    expect(find.textContaining('Next automatic retry at'), findsOneWidget);

    final retryAll = find.byKey(const ValueKey('retryAllButton'));
    await tester.tap(retryAll);
    await pumpTurns(tester, 12);
    await tester.pumpAndSettle();

    expect(harness.syncRepository.retryAllCalls, 1);
    expect(find.byKey(const ValueKey('syncEmptyState')), findsOneWidget);
    expect(find.text('All caught up'), findsOneWidget);
    expect(find.text('Everything is in sync'), findsOneWidget);
    expect(find.byKey(const ValueKey('retryAllButton')), findsNothing);
    await unmountOrbitApp(tester);
  });

  orbitTest('sync centre explains that queued changes wait while offline', (tester) async {
    final harness = await pumpHome(
      tester,
      online: false,
      queue: [
        queueItem(
          id: 7,
          contactName: 'Grace Hopper',
          type: MutationType.create,
          status: MutationStatus.pending,
        ),
      ],
    );

    expect(find.text('1 pending'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('syncBadge')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('syncOfflineBanner')), findsOneWidget);
    expect(
      find.text(
        'You\'re offline. Queued changes will sync automatically when you reconnect.',
      ),
      findsOneWidget,
    );
    expect(find.text('1 change on the way'), findsOneWidget);
    expect(find.byKey(const ValueKey('queueItem_7')), findsOneWidget);
    expect(harness.syncRepository.flushCalls, 0);
    await unmountOrbitApp(tester);
  });

  orbitTest('theme toggle switches to dark mode and remembers the choice after a restart', (tester) async {
    final harness = await pumpHome(tester);
    Brightness brightness() =>
        Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

    expect(brightness(), Brightness.light);
    expect(harness.preferences.getString('orbit_theme_mode'), isNull);

    await tester.tap(find.byKey(const ValueKey('themeToggleButton')));
    await pumpTurns(tester, 10);
    await tester.pumpAndSettle();

    expect(brightness(), Brightness.dark);
    expect(harness.preferences.getString('orbit_theme_mode'), 'dark');

    await unmountOrbitApp(tester);
    await harness.pump(tester);
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();

    expect(brightness(), Brightness.dark);
    await tester.tap(find.byKey(const ValueKey('themeToggleButton')));
    await pumpTurns(tester, 10);
    await tester.pumpAndSettle();
    expect(brightness(), Brightness.light);
    expect(harness.preferences.getString('orbit_theme_mode'), 'light');
    await unmountOrbitApp(tester);
  });

  orbitTest('small screens, large text and unusual names never overflow across the main screens', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.8;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    const longName = 'Maximiliana-Éloïse von Österreich-Zürich 🌟 & Sons International Holdings';
    const longEmail = 'maximiliana.eloise.von.osterreich.zurich@very-long-orbit-domain.example.dev';
    await pumpHome(
      tester,
      queue: [
        queueItem(
          id: 9,
          contactName: longName,
          contactEmail: longEmail,
          status: MutationStatus.failed,
          attempts: 4,
          lastError: 'The server rejected this change because the email domain could not be verified.',
        ),
      ],
      page: usersPage(
        [
          const ContactDto(id: 10),
          contactDto(
            11,
            firstName: 'Maximiliana-Éloïse',
            lastName: 'von Österreich-Zürich 🌟 & Sons International Holdings',
            email: longEmail,
            phone: '+44 (0)20 7946 0958',
            city: 'Baden-Württemberg am Rhein',
          ),
        ],
        total: 2,
        limit: 20,
      ),
    );

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('contactTile_10')),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('contactTile_10')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('contactTile_10')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();
    expect(find.text('Unnamed contact'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('detailBackButton')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('contactTile_11')),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text(longName), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('contactTile_11')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();
    expect(find.text(longName), findsOneWidget);
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -500));
    await pumpTurns(tester, 8);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('detailDeleteButton')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Delete Maximiliana'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('cancelDeleteButton')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('detailEditButton')));
    await pumpTurns(tester, 16);
    await tester.pumpAndSettle();
    expect(find.text('Edit contact'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('formBackButton')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('detailBackButton')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('syncBadge')),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('syncBadge')));
    await pumpTurns(tester, 14);
    await tester.pumpAndSettle();
    expect(find.text('Sync centre'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await pumpTurns(tester, 8);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(640, 360);
    await pumpTurns(tester, 10);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await unmountOrbitApp(tester);
  });
}
