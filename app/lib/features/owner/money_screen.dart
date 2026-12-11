import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../design/format.dart';
import '../../design/theme.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/rs_group.dart';
import '../billing/billing_text.dart';

class MoneyScreen extends StatelessWidget {
  const MoneyScreen({super.key});

  @override
  Widget build(BuildContext context) => DataView((context, data) {
        final l = context.l10n;
        final periods = data.bills.map((b) => b.period).toSet().toList()
          ..sort((a, b) => b.compareTo(a));
        final unpaid = data.unpaid();
        final canSend = data.tenancies.isNotEmpty && !data.thisMonthBilled;
        return RsPage(
          title: l.tabMoney,
          action: canSend
              ? RsButton(
                  label: l.sendMonthBills(formatMonth(context, data.thisMonth)),
                  icon: Icons.send_rounded,
                  variant: RsButtonVariant.primary,
                  block: true,
                  onPressed: () => context.push('/billing-run'),
                )
              : null,
          children: [
            RsGroup(children: [
              RsRow(
                onTap: () => context.push('/report'),
                child: Row(
                  children: [
                    const Icon(Icons.bar_chart_rounded),
                    const SizedBox(width: RsSpacing.s3),
                    Expanded(
                        child: Text(l.monthlyReport,
                            style: context.text.titleMedium)),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ]),
            if (periods.isEmpty) Note(l.noBills),
            for (final period in periods) ...[
              SectionLabel(formatMonth(context, period)),
              RsGroup(children: [
                // Needs action first, paid last.
                for (final bill in [
                  ...unpaid.where((b) => b.period == period),
                  ...data.bills.where(
                      (b) => b.period == period && !unpaid.contains(b)),
                ])
                  billCardFor(context, data, bill,
                      showPeriod: false,
                      onTap: () => context.push('/bill/${bill.id}')),
              ]),
            ],
          ],
        );
      });
}
