import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../../domain/status.dart';
import '../format.dart';
import '../theme.dart';
import 'amount_text.dart';
import 'rs_card.dart';
import 'status_chip.dart';

class ReceiptCard extends StatelessWidget {
  const ReceiptCard({
    super.key,
    required this.receipt,
    required this.unit,
    required this.building,
  });

  final Receipt receipt;
  final String unit;
  final String building;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final muted = context.text.bodyMedium!.copyWith(color: context.rs.inkMuted);
    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: RsSpacing.s1),
          child: SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: RsSpacing.s2,
              children: [
                Text(label, style: muted),
                Text(value,
                    style: context.text.bodyMedium!
                        .copyWith(fontFeatures: rsTabular)),
              ],
            ),
          ),
        );
    return RsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: RsSpacing.s2),
          const StatusChip(UiStatus.confirmed),
          const SizedBox(height: RsSpacing.s3),
          AmountText(receipt.amount, size: AmountSize.hero),
          Text(l.receiptTitle(unit), style: context.text.titleMedium),
          Text(building, style: muted),
          const Divider(height: RsSpacing.s6),
          row(l.receiptNo, receipt.number),
          row(l.paidOn, formatDate(context, receipt.paidOn)),
          row(l.channel, channelLabel(context, receipt.channel)),
          if (receipt.trxId != null) row('TrxID', receipt.trxId!),
          const Divider(height: RsSpacing.s5),
          // The remaining balance is shown even when it is zero.
          Text(l.remainingBalance, style: muted),
          AmountText(receipt.remaining),
        ],
      ),
    );
  }
}
