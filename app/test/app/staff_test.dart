import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/app/router.dart';
import 'package:rentstack/app/settings.dart';
import 'package:rentstack/data/providers.dart';
import 'package:rentstack/design/widgets/rs_nav_dock.dart';
import 'package:rentstack/design/widgets/sync_banner.dart';
import 'package:rentstack/domain/models.dart';

import '../helpers.dart';

void main() {
  Future<ProviderContainer> staff(WidgetTester tester, String location,
      {DateTime Function()? idleClock}) async {
    final c =
        await pumpApp(tester, location: location, idleClock: idleClock);
    tester.view.physicalSize = const Size(360, 2400);
    await tester.pumpAndSettle();
    return c;
  }

  testWidgets('PIN gates staff mode and locks again after 5 minutes idle',
      (tester) async {
    var now = DateTime(2026, 12, 9, 9);
    await staff(tester, '/staff/today', idleClock: () => now);
    expect(find.byType(RsNavDock), findsNothing);
    await unlockStaff(tester);
    expect(find.byType(RsNavDock), findsOneWidget);

    now = now.add(const Duration(minutes: 4));
    await tapOn(tester, find.text('Today').last);
    expect(find.byType(RsNavDock), findsOneWidget);

    now = now.add(const Duration(minutes: 6));
    await tapOn(tester, find.text('Today').last);
    expect(find.byType(RsNavDock), findsNothing);
    expect(find.byKey(const Key('pin-1')), findsOneWidget);
  });

  testWidgets('a wrong PIN does not unlock', (tester) async {
    await staff(tester, '/staff/today');
    for (var i = 0; i < 4; i++) {
      await tapOn(tester, find.byKey(const Key('pin-9')));
    }
    expect(find.byType(RsNavDock), findsNothing);
    expect(find.text('Wrong PIN. Try again.'), findsOneWidget);
  });

  testWidgets('recorded cash shows up for the owner to confirm',
      (tester) async {
    final c = await staff(tester, '/staff/record');
    await unlockStaff(tester);
    await tapOn(tester, find.text('Unit 1B'));
    await tapOn(tester, find.text('Record cash').last);
    final store = c.read(demoStoreProvider);
    final claim = store.claims.last;
    expect(claim.input.channel, PayChannel.cash);
    expect(claim.state, ClaimState.submitted);
    expect(claim.billId, 'bill-2026-11-1B');

    c.read(settingsProvider.notifier).setRole(Role.owner);
    c.read(routerProvider).go('/owner/home');
    await tester.pumpAndSettle();
    expect(find.textContaining('Paid to: Karim'), findsOneWidget);
  });

  testWidgets('offline shows what is queued and clears on reconnect',
      (tester) async {
    final c = await staff(tester, '/staff/today');
    await unlockStaff(tester);
    await offline(tester, c);
    await c
        .read(issueRepoProvider)
        .report('u-1A', IssueCategory.water, null, null);
    await tester.pumpAndSettle();
    expect(find.text('Offline · 1 actions will sync'), findsOneWidget);
    c.read(settingsProvider.notifier).setOffline(false);
    await tester.pumpAndSettle();
    expect(find.byType(SyncBanner), findsNothing);
  });

  testWidgets('issue form asks for photo, then category, then optional note',
      (tester) async {
    final c = await staff(tester, '/staff/today');
    await unlockStaff(tester);
    c.read(routerProvider).push('/report-issue');
    await tester.pumpAndSettle();
    final photo = tester.getTopLeft(find.text('Add photo')).dy;
    final category = tester.getTopLeft(find.text('Water')).dy;
    final note = tester.getTopLeft(find.byKey(const Key('note'))).dy;
    expect(photo, lessThan(category));
    expect(category, lessThan(note));

    final store = c.read(demoStoreProvider);
    final before = store.issues.length;
    await tapOn(tester, find.text('Water'));
    await tapOn(tester, find.text('Send report'));
    expect(store.issues, hasLength(before + 1));
  });

  testWidgets('an issue moves to the next step', (tester) async {
    final c = await staff(tester, '/staff/issues');
    await unlockStaff(tester);
    c.read(routerProvider).push('/issue/issue-2');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Assign'));
    final store = c.read(demoStoreProvider);
    expect(store.issues.firstWhere((i) => i.id == 'issue-2').state,
        IssueState.assigned);
  });
}
