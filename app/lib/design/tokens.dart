// The app's colour, spacing and radius tokens. RentStack/tokens.json holds
// the original design; this file is what ships.
import 'package:flutter/material.dart';

class RsColors extends ThemeExtension<RsColors> {
  const RsColors({
    required this.paper,
    required this.surface,
    required this.surfaceSunken,
    required this.line,
    required this.lineStrong,
    required this.ink,
    required this.inkMuted,
    required this.evergreen,
    required this.onEvergreen,
    required this.evergreenSoft,
    required this.action,
    required this.onAction,
    required this.actionLedge,
    required this.tonalLedge,
    required this.paid,
    required this.paidSoft,
    required this.due,
    required this.dueSoft,
    required this.overdue,
    required this.overdueSoft,
    required this.info,
    required this.infoSoft,
    required this.focusRing,
    required this.scrim,
  });

  final Color paper;
  final Color surface;
  final Color surfaceSunken;
  final Color line;
  final Color lineStrong;
  final Color ink;
  final Color inkMuted;
  final Color evergreen;
  final Color onEvergreen;
  final Color evergreenSoft;
  final Color action;
  final Color onAction;

  /// The darker edge under a main button, and under a soft one.
  final Color actionLedge;
  final Color tonalLedge;
  final Color paid;
  final Color paidSoft;
  final Color due;
  final Color dueSoft;
  final Color overdue;
  final Color overdueSoft;
  final Color info;
  final Color infoSoft;
  final Color focusRing;
  final Color scrim;

  static const light = RsColors(
    paper: Color(0xFFFAFAF7),
    surface: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFF1F1EC),
    line: Color(0xFFE3E2DB),
    lineStrong: Color(0xFF85837A),
    ink: Color(0xFF1C1C19),
    inkMuted: Color(0xFF5C5A53),
    evergreen: Color(0xFF2E5E3E),
    onEvergreen: Color(0xFFFFFFFF),
    evergreenSoft: Color(0xFFE6EBE2),
    action: Color(0xFF2E5E3E),
    onAction: Color(0xFFFFFFFF),
    actionLedge: Color(0xFF1B3D29),
    tonalLedge: Color(0xFFC9D2C2),
    paid: Color(0xFF2F6B3C),
    paidSoft: Color(0xFFE4ECDF),
    due: Color(0xFF7D5710),
    dueSoft: Color(0xFFF3EAD3),
    overdue: Color(0xFFA63A2B),
    overdueSoft: Color(0xFFF4E1DB),
    info: Color(0xFF3F5F7F),
    infoSoft: Color(0xFFE3EAF0),
    focusRing: Color(0xFF2E5E3E),
    scrim: Color.fromRGBO(20, 20, 17, 0.48),
  );

  static const dark = RsColors(
    paper: Color(0xFF141412),
    surface: Color(0xFF242420),
    surfaceSunken: Color(0xFF1B1B18),
    line: Color(0xFF33322D),
    lineStrong: Color(0xFF7C7A70),
    ink: Color(0xFFEDECE6),
    inkMuted: Color(0xFFA8A69B),
    evergreen: Color(0xFF8FC49F),
    onEvergreen: Color(0xFF0F1A13),
    evergreenSoft: Color(0xFF1E2A22),
    action: Color(0xFF3F7D55),
    onAction: Color(0xFFFFFFFF),
    actionLedge: Color(0xFF2B5A3B),
    tonalLedge: Color(0xFF2C3A30),
    paid: Color(0xFF9CC9A0),
    paidSoft: Color(0xFF1C2A1E),
    due: Color(0xFFD9B15E),
    dueSoft: Color(0xFF2B2414),
    overdue: Color(0xFFE58B7B),
    overdueSoft: Color(0xFF301B17),
    info: Color(0xFF8FB0D0),
    infoSoft: Color(0xFF1A2430),
    focusRing: Color(0xFF8FC49F),
    scrim: Color.fromRGBO(0, 0, 0, 0.6),
  );

  @override
  RsColors copyWith() => this;

  @override
  RsColors lerp(RsColors? other, double t) {
    if (other == null) return this;
    return RsColors(
      paper: Color.lerp(paper, other.paper, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSunken: Color.lerp(surfaceSunken, other.surfaceSunken, t)!,
      line: Color.lerp(line, other.line, t)!,
      lineStrong: Color.lerp(lineStrong, other.lineStrong, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      evergreen: Color.lerp(evergreen, other.evergreen, t)!,
      onEvergreen: Color.lerp(onEvergreen, other.onEvergreen, t)!,
      evergreenSoft: Color.lerp(evergreenSoft, other.evergreenSoft, t)!,
      action: Color.lerp(action, other.action, t)!,
      onAction: Color.lerp(onAction, other.onAction, t)!,
      actionLedge: Color.lerp(actionLedge, other.actionLedge, t)!,
      tonalLedge: Color.lerp(tonalLedge, other.tonalLedge, t)!,
      paid: Color.lerp(paid, other.paid, t)!,
      paidSoft: Color.lerp(paidSoft, other.paidSoft, t)!,
      due: Color.lerp(due, other.due, t)!,
      dueSoft: Color.lerp(dueSoft, other.dueSoft, t)!,
      overdue: Color.lerp(overdue, other.overdue, t)!,
      overdueSoft: Color.lerp(overdueSoft, other.overdueSoft, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoSoft: Color.lerp(infoSoft, other.infoSoft, t)!,
      focusRing: Color.lerp(focusRing, other.focusRing, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}

abstract final class RsSpacing {
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 24;
  static const double s6 = 32;
  static const double s7 = 48;
}

abstract final class RsRadius {
  static const double sm = 8; // flats, small blocks
  static const double md = 14; // inputs
  static const double button = 28; // a pill, still tidy when a label wraps
  static const double lg = 20; // list groups, sheets
  static const double pill = 999;
}
