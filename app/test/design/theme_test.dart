import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/design/theme.dart';

void main() {
  RsColors colors(Brightness b) =>
      rsTheme(brightness: b, locale: const Locale('en')).extension<RsColors>()!;

  test('light and dark use token colours', () {
    expect(colors(Brightness.light).action, const Color(0xFF14573F));
    expect(colors(Brightness.dark).action, const Color(0xFF1E7F5C));
    expect(colors(Brightness.dark).paper, const Color(0xFF0B1220));
    expect(colors(Brightness.dark).surfaceSunken, const Color(0xFF131B2C));
    expect(colors(Brightness.dark).surface, const Color(0xFF1A2438));
    expect(colors(Brightness.light).paper, const Color(0xFFFFFFFF));
  });

  for (final brightness in Brightness.values) {
    test('every text colour pair is readable ($brightness)', () {
      final c = colors(brightness);
      final pairs = {
        'ink on paper': (c.ink, c.paper),
        'ink on sunken': (c.ink, c.surfaceSunken),
        'muted on paper': (c.inkMuted, c.paper),
        'muted on sunken': (c.inkMuted, c.surfaceSunken),
        'button label': (c.onAction, c.action),
        'tonal button': (c.evergreen, c.evergreenSoft),
        'paid': (c.paid, c.paidSoft),
        'due': (c.due, c.dueSoft),
        'overdue': (c.overdue, c.overdueSoft),
        'overdue on sunken': (c.overdue, c.surfaceSunken),
        'info': (c.info, c.infoSoft),
        'green text on paper': (c.evergreen, c.paper),
        'ink on surface': (c.ink, c.surface),
        'muted on surface': (c.inkMuted, c.surface),
        'paid on paper': (c.paid, c.paper),
        'due on paper': (c.due, c.paper),
        'overdue on paper': (c.overdue, c.paper),
        'info on paper': (c.info, c.paper),
        'paid on sunken': (c.paid, c.surfaceSunken),
        'due on sunken': (c.due, c.surfaceSunken),
        'info on sunken': (c.info, c.surfaceSunken),
        'green text on sunken': (c.evergreen, c.surfaceSunken),
      };
      for (final MapEntry(key: name, value: (fg, bg)) in pairs.entries) {
        final a = fg.computeLuminance(), b = bg.computeLuminance();
        final ratio =
            (a > b ? a + 0.05 : b + 0.05) / (a > b ? b + 0.05 : a + 0.05);
        expect(ratio, greaterThanOrEqualTo(4.5), reason: name);
      }
    });
  }

  for (final brightness in Brightness.values) {
    test('outlines and info blocks stand out from the page ($brightness)', () {
      final c = colors(brightness);
      double ratio(Color x, Color y) {
        final a = x.computeLuminance(), b = y.computeLuminance();
        return (a > b ? a + 0.05 : b + 0.05) / (a > b ? b + 0.05 : a + 0.05);
      }

      expect(ratio(c.lineStrong, c.paper), greaterThanOrEqualTo(3));
      expect(ratio(c.infoSoft, c.paper), greaterThanOrEqualTo(1.1));
      // Light uses white for both; only dark separates them.
      if (brightness == Brightness.dark) {
        expect(ratio(c.surface, c.paper), greaterThanOrEqualTo(1.1));
      }
    });
  }

  test('Bangla body text is larger and taller than English', () {
    final bn = rsTheme(
      brightness: Brightness.light,
      locale: const Locale('bn'),
    ).textTheme.bodyMedium!;
    final en = rsTheme(
      brightness: Brightness.light,
      locale: const Locale('en'),
    ).textTheme.bodyMedium!;
    expect(bn.fontSize, 15);
    expect(bn.height, 24 / 15);
    expect(en.fontSize, 14);
    expect(en.height, 20 / 14);
  });

  test('each button ledge is darker than the face it sits under', () {
    for (final c in [RsColors.light, RsColors.dark]) {
      expect(
        c.actionLedge.computeLuminance(),
        lessThan(c.action.computeLuminance()),
      );
      expect(c.tonalLedge, isNot(c.evergreenSoft));
    }
  });

  test('both languages define exactly the same strings', () {
    Set<String> keys(String lang) =>
        (jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map)
            .keys
            .cast<String>()
            .where((k) => !k.startsWith('@'))
            .toSet();
    expect(keys('bn'), keys('en'));
    expect(keys('en'), isNotEmpty);
  });
}
