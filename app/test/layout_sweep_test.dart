import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Every screen, small phone, double text size, both languages and themes.
const routes = [
  '/welcome',
  '/signin',
  '/role',
  '/onboarding',
  '/owner/home',
  '/owner/units',
  '/owner/money',
  '/owner/more',
  '/staff/today',
  '/staff/issues',
  '/staff/record',
  '/staff/more',
  '/tenant/home',
  '/tenant/bills',
  '/tenant/issues',
  '/tenant/more',
  '/bill/bill-2026-11-1B',
  '/bill/bill-2026-11-3B',
  '/receipt/RS-2026-0001',
  '/billing-run',
  '/report',
  '/channels',
  '/staff-list',
  '/tenancy/u-4B',
  '/issues',
  '/report-issue',
  '/issue/issue-1',
];

void main() {
  for (final lang in ['bn', 'en']) {
    for (final theme in [ThemeMode.light, ThemeMode.dark]) {
      for (final route in routes) {
        testWidgets('$route fits at 200% ($lang, ${theme.name})', (
          tester,
        ) async {
          await pumpApp(
            tester,
            location: route,
            lang: lang,
            textScale: 2,
            theme: theme,
          );
          expect(tester.takeException(), isNull);
          // Scroll to the end so lazily built rows are laid out too.
          final lists = find.byType(Scrollable);
          if (lists.evaluate().isNotEmpty) {
            for (var i = 0; i < 12; i++) {
              await tester.drag(
                lists.first,
                const Offset(0, -400),
                warnIfMissed: false,
              );
              await tester.pump();
            }
          }
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  // Small phone, tablet and wide window: nothing overflows and the content
  // stays in a column no wider than 600.
  const surfaces = {
    'small phone': Size(320, 568),
    'tablet': Size(800, 1280),
    'wide window': Size(1280, 800),
  };
  for (final entry in surfaces.entries) {
    for (final route in [
      '/owner/home',
      '/owner/money',
      '/staff/record',
      '/tenant/home',
      '/bill/bill-2026-11-1B',
      '/billing-run',
      '/welcome',
    ]) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets('$route fits on a ${entry.key} (${theme.name})', (
          tester,
        ) async {
          await pumpApp(
            tester,
            location: route,
            lang: 'bn',
            theme: theme,
            size: entry.value,
          );
          expect(tester.takeException(), isNull);
          final lists = find.byType(Scrollable);
          if (lists.evaluate().isNotEmpty) {
            for (var i = 0; i < 6; i++) {
              await tester.drag(
                lists.first,
                const Offset(0, -400),
                warnIfMissed: false,
              );
              await tester.pump();
            }
          }
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          // No text sits outside the 600 wide column (plus its side padding).
          final centre = entry.value.width / 2;
          for (final t in tester.widgetList<Text>(find.byType(Text))) {
            final box = tester.getRect(find.byWidget(t));
            if (box.isEmpty) continue;
            expect(
              box.left,
              greaterThanOrEqualTo(centre - 300 - 1),
              reason: '${t.data}',
            );
            expect(
              box.right,
              lessThanOrEqualTo(centre + 300 + 1),
              reason: '${t.data}',
            );
          }
        });
      }
    }
  }

  testWidgets('staff screens fit once unlocked, at 200% in Bangla', (
    tester,
  ) async {
    for (final route in ['/staff/today', '/staff/record']) {
      await pumpApp(tester, location: route, lang: 'bn', textScale: 2);
      await unlockStaff(tester);
      expect(tester.takeException(), isNull, reason: route);
      await tester.pumpWidget(const SizedBox());
    }
  });

  // iPhone 14 Pro (393x852) with Dynamic Island (top: 59) and Home Indicator (bottom: 34).
  for (final theme in [ThemeMode.light, ThemeMode.dark]) {
    for (final route in [
      '/welcome',
      '/owner/home',
      '/owner/money',
      '/staff/record',
      '/tenant/home',
      '/bill/bill-2026-11-1B',
      '/receipt/RS-2026-0001',
    ]) {
      testWidgets('$route fits on iPhone 14 Pro (${theme.name})', (
        tester,
      ) async {
        await pumpApp(
          tester,
          location: route,
          lang: 'bn',
          theme: theme,
          size: const Size(393, 852),
          viewPadding: const FakeViewPadding(top: 59, bottom: 34),
        );
        expect(tester.takeException(), isNull);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
