import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/app/app.dart';
import 'package:rentstack/app/router.dart';
import 'package:rentstack/app/settings.dart';
import 'package:rentstack/core/clock.dart';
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
  await tester.pumpWidget(
    MaterialApp(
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
    ),
  );
  await tester.pumpAndSettle();
}

/// Pumps the whole app (a 360x640 phone unless [size] says otherwise),
/// starting at [location].
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  String location = '/welcome',
  String lang = 'en',
  double textScale = 1,
  ThemeMode theme = ThemeMode.light,
  DateTime Function()? idleClock,
  Role? role,
  Size size = const Size(360, 640),
  FakeViewPadding? viewPadding,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  if (viewPadding != null) {
    tester.view.viewPadding = viewPadding;
    tester.view.padding = viewPadding;
  }
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final container = ProviderContainer(
    overrides: [
      initialLocationProvider.overrideWithValue(location),
      if (idleClock != null) idleClockProvider.overrideWithValue(idleClock),
      ...overrides,
    ],
  );
  addTearDown(container.dispose);
  final settings = container.read(settingsProvider.notifier);
  settings.setLanguage(lang);
  settings.setTheme(theme);
  settings.setRole(
    role ??
        (location.startsWith('/staff')
            ? Role.staff
            : location.startsWith('/tenant')
            ? Role.tenant
            : Role.owner),
  );
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const RentStackApp(),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

/// Scrolls to [finder] and taps it.
Future<void> tapOn(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Enters the demo staff PIN.
Future<void> unlockStaff(WidgetTester tester) async {
  if (find.byKey(const Key('pin-1')).evaluate().isEmpty) return;
  for (final digit in ['1', '2', '3', '4']) {
    await tapOn(tester, find.byKey(Key('pin-$digit')));
  }
}

Future<void> offline(WidgetTester tester, ProviderContainer c) async {
  c.read(settingsProvider.notifier).setOffline(true);
  await tester.pumpAndSettle();
}
