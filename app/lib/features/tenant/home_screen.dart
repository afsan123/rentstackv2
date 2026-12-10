import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../data/demo/demo_seed.dart';
import '../../design/theme.dart';
import '../../design/widgets/amount_text.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/status_chip.dart';
import '../../domain/models.dart';
import '../../domain/status.dart';
import '../billing/billing_text.dart';
import '../billing/claim_flow.dart';
import '../billing/pay_channels_list.dart';
import '../issues/issue_text.dart';

/// "What do I owe and is my issue being fixed?"
class TenantHomeScreen extends StatelessWidget {
  const TenantHomeScreen({super.key});

  @override
  Widget build(BuildContext context) => DataView((context, data) {
        final l = context.l10n;
        final tenancy = data.tenancy(demoTenancyId);
        final unit = data.unit(tenancy.unitId);
        final bills = data.billsOf(tenancy.id);
        // Oldest first: pay that one before newer ones.
        final unpaid = bills
            .where((b) => data.status(b) != UiStatus.paid)
            .toList()
            .reversed;
        final payable =
            unpaid.where((b) => data.status(b) != UiStatus.waiting).firstOrNull;
        final current = payable ?? unpaid.firstOrNull;
        final issues = data.issues.where((i) =>
            i.unitId == unit.id &&
            i.state != IssueState.done &&
            i.state != IssueState.closed);

        return RsPage(
          title: l.unitCode(unit.code),
          context_: data.buildingOf(unit).name,
          action: payable == null
              ? null
              : RsButton(
                  label: l.iHavePaid,
                  variant: RsButtonVariant.primary,
                  block: true,
                  onPressed: () => showClaimSheet(context, payable),
                ),
          children: [
            if (current == null) ...[
              const AmountText(0, size: AmountSize.hero),
              Note(l.youOweNothing),
            ] else ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AmountText(current.owed, size: AmountSize.hero),
                  Text(l.youOwe, style: context.text.titleMedium),
                  Note(billPeriodLabel(context, current)),
                ],
              ),
              Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: StatusChip(data.status(current))),
              if (payable == null)
                Note(l.waitingNote)
              else ...[
                SectionLabel(l.howToPay),
                const PayChannelsList(),
              ],
            ],
            if (issues.isNotEmpty) SectionLabel(l.openIssues),
            for (final issue in issues) issueCard(context, data, issue),
            SectionLabel(l.yourBills),
            for (final bill in bills)
              billCardFor(context, data, bill,
                  showTenant: false,
                  onTap: () => context.push('/bill/${bill.id}')),
          ],
        );
      });
}
