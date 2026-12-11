import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../design/format.dart';
import '../../design/theme.dart';
import '../../design/widgets/rs_group.dart';
import 'billing_text.dart';

/// Where this month's bills stand. One calm row instead of a fixed button:
/// sending happens once a month, so it opens the preview only when tapped.
class MonthBillsRow extends StatelessWidget {
  const MonthBillsRow({super.key, required this.data});

  final AppData data;

  @override
  Widget build(BuildContext context) {
    if (data.tenancies.isEmpty) return const SizedBox.shrink();
    final l = context.l10n;
    final c = context.rs;
    final month = data.thisMonth;
    final billed = {
      for (final b in data.bills)
        if (b.period == month) b.tenancyId
    };
    final ready = data.tenancies.where((t) => !billed.contains(t.id)).length;
    final sentTo = data.tenancies
        .where((t) => billed.contains(t.id) && t.phone != null)
        .length;
    final noPhone = data.tenancies
        .where((t) => billed.contains(t.id) && t.phone == null)
        .length;

    final (IconData icon, Color color, String line) = ready > 0
        ? (Icons.schedule, c.due, l.billsNotSent(ready))
        : noPhone > 0
            ? (Icons.info_outline, c.due, l.billsSentNoPhone(sentTo, noPhone))
            : (Icons.check_circle_outline, c.paid, l.billsSent(sentTo));

    return RsGroup(children: [
      RsRow(
        onTap: ready > 0 ? () => context.push('/billing-run') : null,
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: RsSpacing.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.monthBillsTitle(formatMonth(context, month)),
                      style: context.text.titleMedium),
                  Text(localDigits(context, line),
                      style: context.text.bodyMedium!.copyWith(
                          color: color, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            if (ready > 0) const Icon(Icons.chevron_right),
          ],
        ),
      ),
    ]);
  }
}
