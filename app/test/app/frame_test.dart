import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/app/settings.dart';
import 'package:rentstack/design/theme.dart';
import 'package:rentstack/design/widgets/bill_card.dart';
import 'package:rentstack/design/widgets/rs_header.dart';
import 'package:rentstack/design/widgets/rs_nav_dock.dart';
import 'package:rentstack/design/widgets/unit_grid.dart';

import '../helpers.dart';

void main() {
  Future<void> scrollToEnd(WidgetTester tester) async {
    await tester.drag(
        find.byType(CustomScrollView).first, const Offset(0, -5000));
    await tester.pumpAndSettle();
  }

  testWidgets('the header shrinks to a slim bar on scroll', (tester) async {
    await pumpApp(tester, location: '/owner/home');
    double height() => tester.getSize(find.byType(RsHeaderBar)).height;
    final atRest = height();
    await scrollToEnd(tester);
    expect(height(), lessThan(atRest));
    expect(height(), 56);
    expect(find.text('Rahman Villa'), findsOneWidget);
  });

  testWidgets('the header follows a theme change', (tester) async {
    final c = await pumpApp(tester, location: '/owner/home');
    Color? header() => tester
        .widget<Material>(find
            .ancestor(
                of: find.byType(RsHeaderBar), matching: find.byType(Material))
            .first)
        .color;
    expect(header(), RsColors.light.paper);
    c.read(settingsProvider.notifier).setTheme(ThemeMode.dark);
    await tester.pumpAndSettle();
    expect(header(), RsColors.dark.paper);
  });

  testWidgets('a pushed screen has a back button, a tab does not',
      (tester) async {
    await pumpApp(tester, location: '/owner/money');
    expect(find.byType(BackButton), findsNothing);
    await tapOn(tester, find.text('Monthly report'));
    await tapOn(tester, find.byType(BackButton));
    expect(find.byType(RsNavDock), findsOneWidget);
  });

  testWidgets('tapping a dock tab switches screens', (tester) async {
    await pumpApp(tester, location: '/owner/home');
    await tapOn(
        tester,
        find.descendant(
            of: find.byType(RsNavDock), matching: find.text('Units')));
    expect(find.byType(UnitGrid), findsOneWidget);
    expect(tester.widget<RsNavDock>(find.byType(RsNavDock)).selectedIndex, 1);
  });

  testWidgets('the last row can scroll clear of the dock', (tester) async {
    // The tenant's bill list has no sticky button between it and the dock.
    await pumpApp(tester, location: '/tenant/bills');
    await scrollToEnd(tester);
    expect(tester.getBottomLeft(find.byType(BillCard).last).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.byType(RsNavDock)).dy));
  });

  testWidgets('a sticky button sits above the dock', (tester) async {
    await pumpApp(tester, location: '/owner/home');
    expect(
        tester
            .getBottomLeft(find.textContaining('December 2026 bills'))
            .dy,
        lessThan(tester.getTopLeft(find.byType(RsNavDock)).dy));
  });
}
