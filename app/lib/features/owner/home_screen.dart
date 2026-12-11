import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../design/format.dart';
import '../../design/theme.dart';
import '../../design/widgets/amount_text.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/rs_group.dart';
import '../../domain/models.dart';
import '../../domain/status.dart';
import '../billing/billing_text.dart';
import '../billing/claim_review.dart';
import 'building_view.dart';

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
        final late = unpaid
            .where((b) => data.status(b) == UiStatus.overdue)
            .map((b) => data.unitOfBill(b).id)
            .toSet()
            .length;
        final canSend = data.tenancies.isNotEmpty && !data.thisMonthBilled;

        return RsPage(
          title: data.buildings.length == 1
              ? data.buildings.first.name
              : l.allBuildings,
          context_: l.updatedNow(month),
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Note(l.collected),
                AmountText(collected, size: AmountSize.hero),
                Wrap(
                  spacing: RsSpacing.s3,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Note(l.ofBilled(takaLabel(context, billed))),
                    if (late > 0)
                      Text(
                        localDigits(context, l.flatsLate('$late')),
                        style: context.text.labelLarge!
                            .copyWith(color: context.rs.overdue),
                      ),
                  ],
                ),
              ],
            ),
            // The building fills in as rent arrives.
            for (final building in data.buildings) ...[
              if (data.buildings.length > 1) SectionLabel(building.name),
              BuildingView(data: data, building: building),
            ],
            if (waiting.isNotEmpty) ...[
              SectionLabel(l.needsYou),
              RsGroup(children: [
                for (final (i, claim) in waiting.indexed)
                  ClaimReview(
                    key: ValueKey(claim.id),
                    data: data,
                    claim: claim,
                    // The sticky action, when shown, is the one primary.
                    primary: !canSend && i == 0,
                  ),
              ]),
            ],
            SectionLabel(l.unpaidUnits),
            if (unpaid.isEmpty)
              Note(l.everyonePaid(month))
            else
              RsGroup(children: [
                for (final bill in unpaid)
                  billCardFor(context, data, bill,
                      showPeriod: bill.period != period,
                      onTap: () => context.push('/bill/${bill.id}')),
              ]),
          ],
        );
      });
}
