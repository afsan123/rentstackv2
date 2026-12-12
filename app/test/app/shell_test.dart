import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/data/providers.dart';
import 'package:rentstack/design/widgets/rs_nav_dock.dart';

import '../helpers.dart';

void main() {
  const tabs = {
    '/owner/home': ['Home', 'Units', 'Money', 'More'],
    '/staff/today': ['Today', 'Issues', 'Record', 'More'],
    '/tenant/home': ['Home', 'Bills', 'Issues', 'More'],
  };
  for (final entry in tabs.entries) {
    testWidgets('${entry.key} has exactly its four tabs', (tester) async {
      await pumpApp(tester, location: entry.key);
      if (entry.key.startsWith('/staff')) await unlockStaff(tester);
      final bar = tester.widget<RsNavDock>(find.byType(RsNavDock));
      expect([
        for (final d in bar.destinations) d.label
      ], entry.value);
    });
  }

  testWidgets('sign in with any valid phone and code reaches the role picker',
      (tester) async {
    await pumpApp(tester, location: '/signin');
    await tester.enterText(find.byType(TextField), '01712345678');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Send code'));
    await tester.enterText(find.byKey(const Key('otp')), '123456');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Verify code'));
    expect(find.text('Who are you?'), findsOneWidget);
  });

  testWidgets('onboarding creates the building and lands on owner home',
      (tester) async {
    final container = await pumpApp(tester, location: '/onboarding');
    await tester.enterText(find.byKey(const Key('buildingName')), 'Noor House');
    await tester.enterText(find.byKey(const Key('area')), 'Mirpur 10');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Next'));
    // 4 floors x 3 units is the default grid.
    await tapOn(tester, find.text('Next'));
    await tester.enterText(find.byKey(const Key('defaultRent')), '15000');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Finish setup'));
    final store = container.read(demoStoreProvider);
    final building = store.buildings.singleWhere((b) => b.name == 'Noor House');
    final units =
        store.units.where((u) => u.buildingId == building.id).toList();
    expect(units, hasLength(12));
    expect(units.every((u) => u.rent == 1500000), isTrue);
    expect(find.byType(RsNavDock), findsOneWidget);
  });
}
