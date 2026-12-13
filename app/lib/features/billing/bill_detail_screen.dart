import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../app/settings.dart';
import '../../data/providers.dart';
import '../../design/format.dart';
import '../../design/theme.dart';
import '../../design/widgets/amount_text.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/rs_card.dart';
import '../../design/widgets/rs_group.dart';
import '../../design/widgets/status_chip.dart';
import '../../domain/models.dart';
import '../../domain/status.dart';
import 'adjustment_sheet.dart';
import 'billing_text.dart';
import 'claim_flow.dart';
import 'claim_review.dart';
import 'pay_channels_list.dart';

class BillDetailScreen extends ConsumerWidget {
  const BillDetailScreen({super.key, required this.billId});

  final String billId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(settingsProvider).role;
    final mode = ref.watch(appModeProvider);
    return DataView((context, data) {
      final l = context.l10n;
      final bill = data.bills.where((b) => b.id == billId).firstOrNull;
      final ownTenancyId = data.activeTenancy(mode)?.id;
      // A tenant can only open their own bills.
      if (bill == null ||
          (role == Role.tenant && bill.tenancyId != ownTenancyId)) {
        return RsPage(title: l.bill, children: [Note(l.loadError)]);
      }
      final unit = data.unitOfBill(bill);
      final status = data.status(bill);
      final claims = data.claims.where((c) => c.billId == bill.id).toList();
      final receipts =
          data.receipts.where((r) => r.billId == bill.id).toList();
      final owed = status == UiStatus.paid ? 0 : bill.owed;

      Widget line(String label, Poisha amount, [TextStyle? style]) => Row(
            children: [
              Expanded(child: Text(label, style: style)),
              const SizedBox(width: RsSpacing.s2),
              Expanded(flex: 2, child: Align(alignment: AlignmentDirectional.centerEnd, child: AmountText(amount))),
            ],
          );

      final waiting = status == UiStatus.waiting;
      final canClaim = role == Role.tenant && owed > 0 && !waiting;

      return RsPage(
        title: l.billTitle(unit.code),
        context_: formatMonth(context, bill.period),
        action: canClaim
            ? RsButton(
                label: l.iHavePaid,
                variant: RsButtonVariant.primary,
                block: true,
                onPressed: () => showClaimSheet(context, bill),
              )
            : null,
        children: [
          // The amount owed comes before any other text.
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AmountText(owed, size: AmountSize.hero),
              Note(l.stillOwed),
            ],
          ),
          Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusChip(status)),
          Note(billPeriodLabel(context, bill)),
          RsCard(
            child: Column(
              children: [
                for (final item in bill.items)
                  line(itemLabel(context, item), item.amount),
                const Divider(height: RsSpacing.s4),
                line(l.billTotal, bill.total, context.text.titleMedium),
              ],
            ),
          ),
          for (final claim in claims)
            if (claim.state == ClaimState.rejected)
              RsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const StatusChip(UiStatus.notMatched),
                    const SizedBox(height: RsSpacing.s2),
                    Text(l.rejectedClaim(
                        takaLabel(context, claim.input.amount),
                        claim.rejectReason ?? '')),
                  ],
                ),
              )
            else if (claim.state == ClaimState.submitted && role == Role.owner)
              RsGroup(children: [
                ClaimReview(data: data, claim: claim, primary: true),
              ]),
          if (role == Role.tenant && waiting) Note(l.waitingNote),
          if (canClaim) ...[
            SectionLabel(l.howToPay),
            const PayChannelsList(),
          ],
          if (role == Role.owner)
            RsButton(
              label: l.addAdjustment,
              block: true,
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useRootNavigator: true,
                builder: (_) => AdjustmentSheet(billId: bill.id),
              ),
            ),
          if (receipts.isNotEmpty) SectionLabel(l.receipts),
          if (receipts.isNotEmpty)
            RsGroup(children: [
              for (final r in receipts)
                RsRow(
                  onTap: () => context.push('/receipt/${r.number}'),
                  child: Row(
                    children: [
                      Expanded(
                          flex: 3,
                          child: Text(
                              '${r.number} · ${formatDate(context, r.paidOn)}')),
                      const SizedBox(width: RsSpacing.s3),
                      Expanded(flex: 2, child: Align(alignment: AlignmentDirectional.centerEnd, child: AmountText(r.amount))),
                    ],
                  ),
                ),
            ]),
        ],
      );
    });
  }
}
