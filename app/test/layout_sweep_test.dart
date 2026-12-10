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
        testWidgets('$route fits at 200% ($lang, ${theme.name})',
            (tester) async {
          await pumpApp(tester,
              location: route, lang: lang, textScale: 2, theme: theme);
          expect(tester.takeException(), isNull);
          // Scroll to the end so lazily built rows are laid out too.
          final lists = find.byType(Scrollable);
          if (lists.evaluate().isNotEmpty) {
            for (var i = 0; i < 12; i++) {
              await tester.drag(lists.first, const Offset(0, -400),
                  warnIfMissed: false);
              await tester.pump();
            }
          }
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  testWidgets('staff screens fit once unlocked, at 200% in Bangla',
      (tester) async {
    for (final route in ['/staff/today', '/staff/record']) {
      await pumpApp(tester, location: route, lang: 'bn', textScale: 2);
      await unlockStaff(tester);
      expect(tester.takeException(), isNull, reason: route);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
