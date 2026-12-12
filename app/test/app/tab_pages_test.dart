import 'dart:ui' show AccessibilityFeatures;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  Finder page(int i) => find.byKey(Key('tab-page-$i'), skipOffstage: false);
  Finder fade(int i) => find.byKey(Key('tab-fade-$i'), skipOffstage: false);
  Finder slide(int i) => find.byKey(Key('tab-slide-$i'), skipOffstage: false);

  bool hidden(WidgetTester tester, int i) =>
      tester.widget<Offstage>(page(i)).offstage;
  double opacity(WidgetTester tester, int i) =>
      tester.widget<Opacity>(fade(i)).opacity;
  double dx(WidgetTester tester, int i) =>
      tester.widget<Transform>(slide(i)).transform.getTranslation().x;

  /// Taps a dock tab, lets the bar and then the router move, then waits [ms].
  Future<void> switchTo(WidgetTester tester, int i, {int ms = 30}) async {
    await tester.tap(find.byKey(Key('dock-tab-$i')));
    await tester.pump();
    await tester.pump();
    await tester.pump(Duration(milliseconds: ms));
  }

  testWidgets('Home to Units crossfades, then only Units is left', (
    tester,
  ) async {
    await pumpApp(tester, location: '/owner/home');
    await switchTo(tester, 1);
    expect(hidden(tester, 0), isFalse, reason: 'Home is still fading out');
    expect(hidden(tester, 1), isFalse);
    expect(opacity(tester, 0), inExclusiveRange(0.0, 1.0));
    expect(opacity(tester, 1), inExclusiveRange(0.0, 1.0));

    await tester.pumpAndSettle();
    expect(hidden(tester, 0), isTrue);
    expect(hidden(tester, 1), isFalse);
    expect(opacity(tester, 1), 1);
    expect(dx(tester, 1), 0);
  });

  testWidgets('the slide follows the direction of travel', (tester) async {
    await pumpApp(tester, location: '/owner/home');
    await switchTo(tester, 1);
    expect(
      dx(tester, 1),
      greaterThan(0),
      reason: 'Units comes in from the right',
    );
    expect(dx(tester, 0), lessThan(0), reason: 'Home leaves to the left');
    await tester.pumpAndSettle();

    await switchTo(tester, 0);
    expect(dx(tester, 0), lessThan(0), reason: 'Home comes in from the left');
    expect(dx(tester, 1), greaterThan(0), reason: 'Units leaves to the right');
  });

  testWidgets('only the page coming in takes taps', (tester) async {
    await pumpApp(tester, location: '/owner/home');
    await switchTo(tester, 1);
    IgnorePointer ignore(int i) => tester.widget<IgnorePointer>(
      find.byKey(Key('tab-ignore-$i'), skipOffstage: false),
    );
    expect(ignore(0).ignoring, isTrue);
    expect(ignore(1).ignoring, isFalse);
  });

  testWidgets('a tab keeps its scroll position', (tester) async {
    await pumpApp(tester, location: '/owner/home');
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    double offset() => tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;
    final before = offset();
    expect(before, greaterThan(0));

    await switchTo(tester, 1);
    await tester.pumpAndSettle();
    await switchTo(tester, 0);
    await tester.pumpAndSettle();
    expect(offset(), before);
  });

  testWidgets('with animations off the switch is instant', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const _NoAnimations();
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpApp(tester, location: '/owner/home');
    await switchTo(tester, 1, ms: 1);
    expect(hidden(tester, 0), isTrue);
    expect(opacity(tester, 1), 1);
  });
}

class _NoAnimations implements AccessibilityFeatures {
  const _NoAnimations();
  @override
  bool get disableAnimations => true;
  @override
  dynamic noSuchMethod(Invocation invocation) => false;
}
