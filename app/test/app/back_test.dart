import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/app/router.dart';

import '../helpers.dart';

/// The system back gesture, as the phone sends it to the app.
void main() {
  var exits = 0;

  setUp(() => exits = 0);

  void trackExit(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  Future<void> back(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  Future<ProviderContainer> open(WidgetTester tester, String location) async {
    trackExit(tester);
    return pumpApp(tester, location: location);
  }

  String where(ProviderContainer c) => c
      .read(routerProvider)
      .routerDelegate
      .currentConfiguration
      .last
      .matchedLocation;

  const hint = 'Press back again to exit';

  for (final (from, to) in [
    ('/owner/units', '/owner/home'),
    ('/owner/money', '/owner/home'),
    ('/owner/more', '/owner/home'),
    ('/staff/issues', '/staff/today'),
    ('/staff/more', '/staff/today'),
    ('/tenant/bills', '/tenant/home'),
    ('/tenant/more', '/tenant/home'),
  ]) {
    testWidgets('back from $from goes to the first tab, not out of the app', (
      tester,
    ) async {
      final c = await open(tester, from);
      await back(tester);
      expect(where(c), to);
      expect(exits, 0);
      expect(find.text(hint), findsNothing);
    });
  }

  testWidgets('on the first tab, back asks once and exits on the second', (
    tester,
  ) async {
    await open(tester, '/owner/home');
    await back(tester);
    expect(find.text(hint), findsOneWidget);
    expect(exits, 0);
    await back(tester);
    expect(exits, 1);
  });

  testWidgets('the exit hint expires after a couple of seconds', (
    tester,
  ) async {
    await open(tester, '/owner/home');
    await back(tester);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    await back(tester);
    expect(exits, 0);
    expect(find.text(hint), findsOneWidget);
  });

  testWidgets('back from a bill returns to where you came from', (
    tester,
  ) async {
    final c = await open(tester, '/owner/home');
    c.read(routerProvider).push('/bill/bill-2026-11-1B');
    await tester.pumpAndSettle();
    await back(tester);
    expect(where(c), '/owner/home');
    expect(exits, 0);
    expect(find.text(hint), findsNothing);
  });

  testWidgets('sign-in: back leaves the code step, then the screen', (
    tester,
  ) async {
    final c = await open(tester, '/welcome');
    await tapOn(tester, find.text('Continue'));
    expect(where(c), '/signin');
    await tester.enterText(find.byType(TextField).first, '01700000000');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Send code'));
    expect(find.byKey(const Key('otp')), findsOneWidget);
    await back(tester);
    expect(find.byKey(const Key('otp')), findsNothing);
    expect(where(c), '/signin');
    await back(tester);
    expect(where(c), '/welcome');
    expect(exits, 0);
  });

  testWidgets('welcome asks before exiting', (tester) async {
    await open(tester, '/welcome');
    await back(tester);
    expect(find.text(hint), findsOneWidget);
    expect(exits, 0);
  });

  testWidgets('switch role from More returns to More on back', (tester) async {
    final c = await open(tester, '/owner/more');
    await tapOn(tester, find.text('Switch role'));
    expect(where(c), '/role');
    await back(tester);
    expect(where(c), '/owner/more');
    expect(exits, 0);
  });

  testWidgets('setup building: back goes one step, and asks before dropping '
      'typed text', (tester) async {
    final c = await open(tester, '/role');
    await tapOn(tester, find.text('Set up a new building'));
    expect(where(c), '/onboarding');
    // Nothing typed: leaves at once.
    await back(tester);
    expect(where(c), '/role');
    await tapOn(tester, find.text('Set up a new building'));
    await tester.enterText(
      find.byKey(const Key('buildingName')),
      'Green Villa',
    );
    await tester.enterText(find.byKey(const Key('area')), 'Mirpur');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Next'));
    expect(find.byKey(const Key('buildingName')), findsNothing);
    await back(tester);
    expect(find.byKey(const Key('buildingName')), findsOneWidget);
    expect(where(c), '/onboarding');
    // Typed text: asks first.
    await back(tester);
    expect(find.text('Discard changes?'), findsOneWidget);
    await tapOn(tester, find.text('Keep editing'));
    expect(where(c), '/onboarding');
    await back(tester);
    await tapOn(tester, find.text('Discard'));
    expect(where(c), '/role');
  });

  testWidgets('a report with a chosen category asks before closing', (
    tester,
  ) async {
    final c = await open(tester, '/owner/home');
    c.read(routerProvider).push('/report-issue');
    await tester.pumpAndSettle();
    // Untouched form: closes at once.
    await back(tester);
    expect(where(c), '/owner/home');
    c.read(routerProvider).push('/report-issue');
    await tester.pumpAndSettle();
    await tapOn(tester, find.byType(ChoiceChip).first);
    await back(tester);
    expect(find.text('Discard changes?'), findsOneWidget);
    await tapOn(tester, find.text('Discard'));
    expect(where(c), '/owner/home');
  });
}
