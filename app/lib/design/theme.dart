import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'tokens.dart';

export 'tokens.dart';

const rsFontFamily = 'NotoSansBengali';
const rsFontFallback = ['Inter'];

extension RsContext on BuildContext {
  RsColors get rs => Theme.of(this).extension<RsColors>()!;
  AppLocalizations get l10n => AppLocalizations.of(this);
  TextTheme get text => Theme.of(this).textTheme;
}

/// Tabular figures for every amount.
const rsTabular = [FontFeature.tabularFigures()];

TextTheme _textTheme(bool bn, Color ink) {
  TextStyle s(double size, double line, [FontWeight w = FontWeight.w400]) =>
      TextStyle(
        fontFamily: rsFontFamily,
        fontFamilyFallback: rsFontFallback,
        fontSize: size,
        height: line / size,
        fontWeight: w,
        color: ink,
        letterSpacing: 0,
        leadingDistribution: TextLeadingDistribution.even,
      );
  const b = FontWeight.w600;
  return TextTheme(
    displaySmall: bn ? s(40, 54, b) : s(40, 48, b), // amount-hero
    headlineSmall: bn ? s(24, 36, b) : s(24, 32, b), // headline
    titleLarge: bn ? s(20, 30, b) : s(20, 28, b), // title
    titleMedium: bn ? s(16, 26, b) : s(16, 24, b),
    bodyLarge: bn ? s(16, 26) : s(16, 24), // body-large
    bodyMedium: bn ? s(15, 24) : s(14, 20), // body
    labelLarge: bn ? s(14, 22, b) : s(14, 20, b), // label
    labelMedium: bn ? s(13, 20, b) : s(12, 16, b),
    bodySmall: bn ? s(13, 20) : s(12, 16), // caption
  );
}

ThemeData rsTheme({required Brightness brightness, required Locale locale}) {
  final c = brightness == Brightness.light ? RsColors.light : RsColors.dark;
  final text = _textTheme(locale.languageCode == 'bn', c.ink);
  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(RsRadius.md),
    borderSide: BorderSide(color: c.lineStrong),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: rsFontFamily,
    fontFamilyFallback: rsFontFallback,
    extensions: [c],
    textTheme: text,
    scaffoldBackgroundColor: c.paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: RsColors.light.evergreen,
      brightness: brightness,
    ).copyWith(
      primary: c.evergreen,
      onPrimary: c.onEvergreen,
      secondaryContainer: c.evergreenSoft,
      onSecondaryContainer: c.evergreen,
      surface: c.surface,
      onSurface: c.ink,
      onSurfaceVariant: c.inkMuted,
      outline: c.lineStrong,
      outlineVariant: c.line,
      error: c.overdue,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.paper,
      foregroundColor: c.ink,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: text.headlineSmall,
      titleSpacing: RsSpacing.s4 + RsSpacing.s1,
      toolbarHeight: 80,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 72,
      indicatorColor: c.evergreenSoft,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
          color: s.contains(WidgetState.selected) ? c.evergreen : c.inkMuted)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => text.labelMedium!
          .copyWith(
              color: s.contains(WidgetState.selected) ? c.ink : c.inkMuted)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: c.paper,
        selectedBackgroundColor: c.evergreenSoft,
        selectedForegroundColor: c.evergreen,
        side: BorderSide(color: c.lineStrong),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RsRadius.md)),
      ),
    ),
    // One quiet transition everywhere.
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
    }),
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      modalBarrierColor: c.scrim,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(RsRadius.lg)),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: c.surface,
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: c.focusRing, width: 2)),
      helperMaxLines: 4,
      errorMaxLines: 4,
      errorStyle: text.bodySmall!
          .copyWith(color: c.overdue, fontWeight: FontWeight.w600),
    ),
  );
}
