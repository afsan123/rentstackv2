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
    paper: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFF3F5F4),
    line: Color(0xFFE4E9E6),
    lineStrong: Color(0xFF7A847E),
    ink: Color(0xFF111915),
    inkMuted: Color(0xFF56635D),
    evergreen: Color(0xFF14573F),
    onEvergreen: Color(0xFFFFFFFF),
    evergreenSoft: Color(0xFFE3F0E9),
    action: Color(0xFF14573F),
    onAction: Color(0xFFFFFFFF),
    actionLedge: Color(0xFF0B3A29),
    tonalLedge: Color(0xFFC3DACD),
    paid: Color(0xFF1F6B3F),
    paidSoft: Color(0xFFE5F2E8),
    due: Color(0xFF8A5A00),
    dueSoft: Color(0xFFFBF1DC),
    overdue: Color(0xFF9B1C17),
    overdueSoft: Color(0xFFFBE9E7),
    info: Color(0xFF2F5D8A),
    infoSoft: Color(0xFFE7F0F8),
    focusRing: Color(0xFF14573F),
    scrim: Color.fromRGBO(11, 18, 15, 0.48),
  );

  static const dark = RsColors(
    paper: Color(0xFF0A0A0B),
    surface: Color(0xFF1F1F22),
    surfaceSunken: Color(0xFF161618),
    line: Color(0xFF27272A),
    lineStrong: Color(0xFF71717A),
    ink: Color(0xFFF4F4F5),
    inkMuted: Color(0xFFA1A1AA),
    evergreen: Color(0xFF5FD39A),
    onEvergreen: Color(0xFF04140C),
    evergreenSoft: Color(0xFF12291F),
    action: Color(0xFF1E7F5C),
    onAction: Color(0xFFFFFFFF),
    actionLedge: Color(0xFF125239),
    tonalLedge: Color(0xFF1D4636),
    paid: Color(0xFF5FD39A),
    paidSoft: Color(0xFF10261C),
    due: Color(0xFFE8B75A),
    dueSoft: Color(0xFF282010),
    overdue: Color(0xFFFF8A80),
    overdueSoft: Color(0xFF2C1615),
    info: Color(0xFF8AB8F0),
    infoSoft: Color(0xFF101D2E),
    focusRing: Color(0xFF5FD39A),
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
