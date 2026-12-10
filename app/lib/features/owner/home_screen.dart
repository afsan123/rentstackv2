import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../design/format.dart';
import '../../design/theme.dart';
import '../../design/widgets/amount_text.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/rs_card.dart';
import '../../domain/models.dart';
import '../billing/billing_text.dart';
import '../billing/claim_review.dart';

/// "Who hasn't paid this month, and what needs my confirmation?"
class OwnerHomeScreen extends StatelessWidget {
  const OwnerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) => DataView((context, data) {
        final l = context.l10n;
        final period = data.latestPeriod;
        final month = formatMonth(context, period);
        final inPeriod = data.bills.where((b) => b.period == period);
        final billed = inPeriod.fold(0, (s, b) => s + b.total);
        final collected = inPeriod.fold(0, (s, b) => s + b.paid);
        final waiting = [
          for (final c in data.claims)
            if (c.state == ClaimState.submitted) c
        ];
        final unpaid = data.unpaid();
        final canSend = data.tenancies.isNotEmpty && !data.thisMonthBilled;

        return RsPage(
          title: data.buildings.length == 1
              ? data.buildings.first.name
              : l.allBuildings,
          context_: month,
          action: canSend
              ? RsButton(
                  label: l.sendMonthBills(formatMonth(context, data.thisMonth)),
                  variant: RsButtonVariant.primary,
                  block: true,
                  onPressed: () => context.push('/billing-run'),
                )
              : null,
          children: [
            RsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Note(l.collected),
                  AmountText(collected, size: AmountSize.hero),
                  Note(l.ofBilled(takaLabel(context, billed))),
                  const SizedBox(height: RsSpacing.s2),
                  LinearProgressIndicator(
                    value: billed == 0 ? 0 : collected / billed,
                    minHeight: 8,
                    color: context.rs.paid,
                    backgroundColor: context.rs.surfaceSunken,
                    borderRadius: BorderRadius.circular(RsRadius.pill),
                  ),
                  const SizedBox(height: RsSpacing.s2),
                  Text(l.updatedNow(month), style: context.text.bodySmall),
                ],
              ),
            ),
            if (waiting.isNotEmpty) SectionLabel(l.needsYou),
            for (final (i, claim) in waiting.indexed)
              ClaimReview(
                key: ValueKey(claim.id),
                data: data,
                claim: claim,
                // The sticky action, when shown, is the screen's one primary.
                primary: !canSend && i == 0,
              ),
            SectionLabel(l.unpaidUnits),
            if (unpaid.isEmpty)
              Note(l.everyonePaid(month))
            else
              for (final bill in unpaid)
                billCardFor(context, data, bill,
                    onTap: () => context.push('/bill/${bill.id}')),
          ],
        );
      });
}
