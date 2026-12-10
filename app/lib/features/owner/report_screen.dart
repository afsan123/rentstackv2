import 'package:flutter/material.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../design/format.dart';
import '../../design/theme.dart';
import '../../design/widgets/amount_text.dart';
import '../../design/widgets/rs_card.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  DateTime? _period;

  @override
  Widget build(BuildContext context) => DataView((context, data) {
        final l = context.l10n;
        final periods = data.bills.map((b) => b.period).toSet().toList()
          ..sort((a, b) => b.compareTo(a));
        if (periods.isEmpty) {
          return RsPage(title: l.monthlyReport, children: [Note(l.noBills)]);
        }
        final period = _period ?? periods.first;
        final bills = data.bills.where((b) => b.period == period).toList()
          ..sort((a, b) =>
              data.unitOfBill(a).code.compareTo(data.unitOfBill(b).code));

        Widget figures(Key? key, String title, Poisha billed, Poisha paid) =>
            RsCard(
              key: key,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.text.titleMedium),
                  Note(l.billed),
                  KeyedSubtree(
                      key: key == null ? null : const Key('total-billed'),
                      child: AmountText(billed)),
                  Note(l.collected),
                  KeyedSubtree(
                      key: key == null ? null : const Key('total-collected'),
                      child: AmountText(paid)),
                ],
              ),
            );

        return RsPage(
          title: l.monthlyReport,
          context_: formatMonth(context, period),
          children: [
            if (periods.length > 1)
              DropdownButtonFormField<DateTime>(
                initialValue: period,
                isExpanded: true,
                items: [
                  for (final p in periods)
                    DropdownMenuItem(
                        value: p, child: Text(formatMonth(context, p))),
                ],
                onChanged: (p) => setState(() => _period = p),
              ),
            figures(
              const Key('totals'),
              l.billTotal,
              bills.fold(0, (s, b) => s + b.total),
              bills.fold(0, (s, b) => s + b.paid),
            ),
            for (final b in bills)
              figures(null, l.unitCode(data.unitOfBill(b).code), b.total, b.paid),
          ],
        );
      });
}
