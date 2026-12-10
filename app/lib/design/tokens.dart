// GENERATED from RentStack/tokens.json. Do not edit by hand.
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
    paper: Color(0xFFF7F5F0),
    surface: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFEFEBE3),
    line: Color(0xFFE6E1D6),
    lineStrong: Color(0xFF7A847E),
    ink: Color(0xFF14211C),
    inkMuted: Color(0xFF5E6B64),
    evergreen: Color(0xFF1F4D3F),
    onEvergreen: Color(0xFFFFFFFF),
    evergreenSoft: Color(0xFFE3EEE8),
    action: Color(0xFFA84A22),
    onAction: Color(0xFFFFFFFF),
    paid: Color(0xFF1F6B3F),
    paidSoft: Color(0xFFE5F2E8),
    due: Color(0xFF8A5A00),
    dueSoft: Color(0xFFFBF1DC),
    overdue: Color(0xFF9B1C17),
    overdueSoft: Color(0xFFFBE9E7),
    info: Color(0xFF2F5D8A),
    infoSoft: Color(0xFFE7F0F8),
    focusRing: Color(0xFF1F4D3F),
    scrim: Color.fromRGBO(11, 18, 15, 0.48),
  );

  static const dark = RsColors(
    paper: Color(0xFF101814),
    surface: Color(0xFF17221D),
    surfaceSunken: Color(0xFF0B120F),
    line: Color(0xFF26332D),
    lineStrong: Color(0xFF6B7A72),
    ink: Color(0xFFECEFEA),
    inkMuted: Color(0xFFA3B0A8),
    evergreen: Color(0xFF8FD0B2),
    onEvergreen: Color(0xFF0B1A13),
    evergreenSoft: Color(0xFF1B3329),
    action: Color(0xFFF0936A),
    onAction: Color(0xFF2A1206),
    paid: Color(0xFF8FD6A8),
    paidSoft: Color(0xFF173324),
    due: Color(0xFFF2C46B),
    dueSoft: Color(0xFF3A2B0E),
    overdue: Color(0xFFFF9C8F),
    overdueSoft: Color(0xFF3E1714),
    info: Color(0xFF9CC3EC),
    infoSoft: Color(0xFF16283B),
    focusRing: Color(0xFF8FD0B2),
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
  static const double sm = 6;
  static const double md = 10;
  static const double lg = 16;
  static const double pill = 999;
}
