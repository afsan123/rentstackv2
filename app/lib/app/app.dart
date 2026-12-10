import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design/theme.dart';
import '../design/widgets/amount_text.dart';
import '../features/staff/pin_lock.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import 'settings.dart';

class RentStackApp extends ConsumerWidget {
  const RentStackApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'RentStack',
      debugShowCheckedModeBanner: false,
      locale: settings.locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: rsTheme(brightness: Brightness.light, locale: settings.locale),
      darkTheme: rsTheme(brightness: Brightness.dark, locale: settings.locale),
      themeMode: settings.theme,
      routerConfig: router,
      builder: (context, child) => DigitScope(
        style: settings.digits,
        child: StaffLock(
          router: router,
          staff: settings.role == Role.staff,
          child: child!,
        ),
      ),
    );
  }
}
