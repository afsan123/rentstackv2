import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../data/providers.dart';
import '../../design/format.dart';
import '../../design/theme.dart';
import '../../design/widgets/amount_text.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/rs_group.dart';
import '../../design/widgets/status_chip.dart';
import '../../domain/models.dart';
import '../../domain/status.dart';
import '../billing/billing_text.dart';
import '../billing/claim_flow.dart';
import '../billing/pay_channels_list.dart';
import '../issues/issue_text.dart';

/// "What do I owe and is my issue being fixed?"
class TenantHomeScreen extends ConsumerWidget {
  const TenantHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(appModeProvider);
    return DataView((context, data) {
        final l = context.l10n;
        final tenancy = data.activeTenancy(mode);
        if (tenancy == null) {
          return RsPage(title: l.tabHome, children: [Note(l.noBills)]);
        }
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
        final lastReceipt = data.receipts
            .where((r) => bills.any((b) => b.id == r.billId))
            .fold<Receipt?>(
                null,
                (latest, r) =>
                    latest == null || r.paidOn.isAfter(latest.paidOn)
                        ? r
                        : latest);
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
              Padding(
                padding: const EdgeInsets.symmetric(vertical: RsSpacing.s4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle_rounded,
                        size: RsSpacing.s7, color: context.rs.paid),
                    const SizedBox(height: RsSpacing.s3),
                    Text(l.youOweNothing, style: context.text.headlineSmall),
                  ],
                ),
              ),
              if (lastReceipt != null)
                RsGroup(children: [
                  RsRow(
                    onTap: () =>
                        context.push('/receipt/${lastReceipt.number}'),
                    child: Row(
                      children: [
                        const Icon(Icons.receipt_long_outlined),
                        const SizedBox(width: RsSpacing.s3),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.lastReceipt,
                                  style: context.text.titleMedium),
                              Note(formatDate(context, lastReceipt.paidOn)),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ]),
            ] else ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AmountText(current.owed, size: AmountSize.hero),
                  Text(l.youOwe, style: context.text.titleMedium),
                  Note(billPeriodLabel(context, current)),
                  const SizedBox(height: RsSpacing.s2),
                  StatusChip(data.status(current)),
                ],
              ),
              if (payable == null)
                Note(l.waitingNote)
              else ...[
                SectionLabel(l.howToPay),
                const PayChannelsList(),
              ],
            ],
            if (issues.isNotEmpty) ...[
              SectionLabel(l.openIssues),
              RsGroup(children: [
                for (final issue in issues) issueCard(context, data, issue),
              ]),
            ],
            SectionLabel(l.yourBills),
            RsGroup(children: [
              for (final bill in bills)
                billCardFor(context, data, bill,
                    showTenant: false,
                    onTap: () => context.push('/bill/${bill.id}')),
            ]),
          ],
        );
      });
  }
}
