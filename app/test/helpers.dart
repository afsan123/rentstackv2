import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/design/theme.dart';
import 'package:rentstack/l10n/app_localizations.dart';

/// Pumps [child] on a 360x640 phone.
Future<void> pumpHost(
  WidgetTester tester,
  Widget child, {
  String lang = 'en',
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    locale: Locale(lang),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: rsTheme(brightness: brightness, locale: Locale(lang)),
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: c!,
    ),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  ));
  await tester.pumpAndSettle();
}
