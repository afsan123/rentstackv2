import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/design/theme.dart';

void main() {
  RsColors colors(Brightness b) =>
      rsTheme(brightness: b, locale: const Locale('en')).extension<RsColors>()!;

  test('light and dark use token colours', () {
    expect(colors(Brightness.light).action, const Color(0xFFA84A22));
    expect(colors(Brightness.dark).action, const Color(0xFFF0936A));
  });

  test('Bangla body text is larger and taller than English', () {
    final bn = rsTheme(brightness: Brightness.light, locale: const Locale('bn'))
        .textTheme
        .bodyMedium!;
    final en = rsTheme(brightness: Brightness.light, locale: const Locale('en'))
        .textTheme
        .bodyMedium!;
    expect(bn.fontSize, 15);
    expect(bn.height, 24 / 15);
    expect(en.fontSize, 14);
    expect(en.height, 20 / 14);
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
