import 'package:flutter/material.dart';

import '../../domain/status.dart';
import '../theme.dart';

/// Word, icon and tone for a status. Colour never carries meaning alone.
({String label, IconData icon, Color fg, Color bg}) statusStyle(
    BuildContext context, UiStatus status) {
  final c = context.rs;
  final l = context.l10n;
  final paid = (c.paid, c.paidSoft);
  final due = (c.due, c.dueSoft);
  final overdue = (c.overdue, c.overdueSoft);
  final info = (c.info, c.infoSoft);
  final neutral = (c.inkMuted, c.surfaceSunken);
  final (String label, IconData icon, (Color, Color) tone) = switch (status) {
    UiStatus.upcoming => (l.statusUpcoming, Icons.event_outlined, info),
    UiStatus.paid => (l.statusPaid, Icons.check_circle_outline, paid),
    UiStatus.confirmed => (l.statusConfirmed, Icons.check_circle_outline, paid),
    UiStatus.due => (l.statusDue, Icons.schedule, due),
    UiStatus.partial => (l.statusPartial, Icons.timelapse, due),
    UiStatus.waiting => (l.statusWaiting, Icons.hourglass_top, due),
    UiStatus.overdue => (l.statusOverdue, Icons.error_outline, overdue),
    UiStatus.notMatched => (l.statusNotMatched, Icons.cancel_outlined, overdue),
    UiStatus.vacant => (l.statusVacant, Icons.remove, neutral),
    UiStatus.occupied => (l.statusOccupied, Icons.person_outline, paid),
    UiStatus.noticeGiven => (l.statusNoticeGiven, Icons.logout, due),
    UiStatus.underRepair => (l.statusUnderRepair, Icons.build_outlined, info),
    UiStatus.info => (l.statusInfo, Icons.info_outline, info),
  };
  return (label: label, icon: icon, fg: tone.$1, bg: tone.$2);
}

class StatusChip extends StatelessWidget {
  const StatusChip(this.status,
      {super.key, this.detail, this.label, this.plain = false});

  final UiStatus status;
  final String? detail;

  /// Replaces the word while keeping the status's tone and icon.
  final String? label;

  /// Word and icon without the filled pill, for use inside list rows.
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final s = statusStyle(context, status);
    return Container(
      padding: plain
          ? EdgeInsets.zero
          : const EdgeInsets.fromLTRB(
              RsSpacing.s2, RsSpacing.s1, RsSpacing.s3, RsSpacing.s1),
      decoration: plain
          ? null
          : BoxDecoration(
              color: s.bg,
              borderRadius: BorderRadius.circular(RsRadius.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(s.icon, size: 16, color: s.fg),
          const SizedBox(width: RsSpacing.s1),
          Flexible(
            child: Text(
              detail == null ? label ?? s.label : '${label ?? s.label} · $detail',
              style: (plain ? context.text.labelMedium! : context.text.labelLarge!)
                  .copyWith(color: s.fg),
            ),
          ),
        ],
      ),
    );
  }
}
