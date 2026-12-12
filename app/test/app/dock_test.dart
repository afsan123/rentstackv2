import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/design/widgets/rs_nav_dock.dart';

import '../helpers.dart';

void main() {
  const destinations = [
    RsDestination(Icons.home_outlined, Icons.home_rounded, 'Home'),
    RsDestination(Icons.apartment_outlined, Icons.apartment_rounded, 'Units'),
    RsDestination(Icons.payments_outlined, Icons.payments_rounded, 'Money'),
    RsDestination(Icons.menu, Icons.menu, 'More'),
  ];

  final selections = <int>[];

  Future<void> pumpDock(WidgetTester tester, {double textScale = 1}) async {
    selections.clear();
    var selected = 0;
    await pumpHost(
      tester,
      SizedBox(
        height: 140,
        child: StatefulBuilder(
          builder: (context, setState) => RsNavDock(
            destinations: destinations,
            selectedIndex: selected,
            onSelected: (i) {
              selections.add(i);
              setState(() => selected = i);
            },
          ),
        ),
      ),
      textScale: textScale,
    );
  }

  Finder stacked(int i) => find.byKey(Key('tab-stacked-$i'));
  Finder row(int i) => find.byKey(Key('tab-row-$i'));
  double opacity(WidgetTester tester, Finder f) =>
      tester.widget<Opacity>(f).opacity;

  testWidgets('at rest the selected tab is side by side and the rest stack', (
    tester,
  ) async {
    await pumpDock(tester);
    expect(row(0), findsOneWidget);
    expect(stacked(0), findsNothing);
    for (final i in [1, 2, 3]) {
      expect(stacked(i), findsOneWidget);
      expect(row(i), findsNothing);
    }
    // One label per tab, so nothing is read twice.
    expect(find.text('Units'), findsOneWidget);
  });

  testWidgets('switching crossfades instead of snapping', (tester) async {
    await pumpDock(tester);
    await tester.tap(find.byKey(const Key('dock-tab-1')));
    await tester.pump(); // first frame: nothing has moved yet
    expect(stacked(1), findsOneWidget);
    expect(opacity(tester, stacked(1)), greaterThan(0.95));
    expect(row(1), findsNothing);

    await tester.pump(const Duration(milliseconds: 30));
    // Part way, the stacked layout is fading out and the new one is not in yet.
    final early = stacked(1).evaluate().isEmpty
        ? 0.0
        : opacity(tester, stacked(1));
    expect(early, lessThan(1));
    expect(early, greaterThan(0));

    await tester.pumpAndSettle();
    expect(stacked(1), findsNothing);
    expect(opacity(tester, row(1)), 1);
    expect(row(0), findsNothing);
    expect(stacked(0), findsOneWidget);
  });

  testWidgets('a label is never squeezed while it is visible', (tester) async {
    await pumpDock(tester);
    double width(Finder layer) => tester
        .getRect(find.descendant(of: layer, matching: find.text('Units')))
        .width;
    await tester.tap(find.byKey(const Key('dock-tab-1')));
    await tester.pumpAndSettle();
    final side = width(row(1));
    await tester.tap(find.byKey(const Key('dock-tab-0')));
    await tester.pumpAndSettle();
    final stack = width(stacked(1));

    // Replay the switch Home -> Units -> Home frame by frame.
    for (final to in [1, 0]) {
      await tester.tap(find.byKey(Key('dock-tab-$to')));
      for (var ms = 0; ms <= 300; ms += 15) {
        await tester.pump(const Duration(milliseconds: 15));
        if (row(1).evaluate().isNotEmpty && opacity(tester, row(1)) > 0.02) {
          expect(
            width(row(1)),
            greaterThanOrEqualTo(side * 0.97),
            reason: 'side-by-side label at ${ms}ms going to $to',
          );
        }
        if (stacked(1).evaluate().isNotEmpty &&
            opacity(tester, stacked(1)) > 0.02) {
          expect(
            width(stacked(1)),
            greaterThanOrEqualTo(stack * 0.97),
            reason: 'stacked label at ${ms}ms going to $to',
          );
        }
      }
    }
  });

  testWidgets('the bar moves on the next frame, then tells the router', (
    tester,
  ) async {
    await pumpDock(tester);
    await tester.tap(find.byKey(const Key('dock-tab-2')));
    expect(selections, isEmpty, reason: 'not inside the tap itself');
    await tester.pump();
    expect(selections, [2]);
  });

  testWidgets('with large text every tab stays stacked', (tester) async {
    await pumpDock(tester, textScale: 2);
    for (final i in [0, 1, 2, 3]) {
      expect(stacked(i), findsOneWidget);
      expect(row(i), findsNothing);
    }
    await tester.tap(find.byKey(const Key('dock-tab-2')));
    await tester.pumpAndSettle();
    expect(stacked(2), findsOneWidget);
    expect(row(2), findsNothing);
  });

  testWidgets('with animations off the switch is instant', (tester) async {
    selections.clear();
    var selected = 0;
    await pumpHost(
      tester,
      SizedBox(
        height: 140,
        child: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: StatefulBuilder(
              builder: (context, setState) => RsNavDock(
                destinations: destinations,
                selectedIndex: selected,
                onSelected: (i) => setState(() => selected = i),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('dock-tab-1')));
    await tester.pump();
    await tester.pump();
    expect(row(1), findsOneWidget);
    expect(stacked(1), findsNothing);
  });
}
