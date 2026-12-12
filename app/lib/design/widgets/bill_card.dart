import 'package:flutter/material.dart';

import '../../domain/status.dart';
import '../theme.dart';
import 'amount_text.dart';
import 'rs_group.dart';
import 'status_chip.dart';

/// One bill as a two-line row: who and how much, then where it stands.
class BillCard extends StatelessWidget {
  const BillCard({
    super.key,
    required this.unit,
    this.tenant,
    required this.period,
    required this.amount,
    required this.status,
    this.statusDetail,
    this.onTap,
    this.showPeriod = true,
  });

  final String unit;
  final String? tenant;
  final String period;
  final Poisha amount;
  final UiStatus status;
  final String? statusDetail;
  final VoidCallback? onTap;

  /// Off where a heading already names the month.
  final bool showPeriod;

  @override
  Widget build(BuildContext context) {
    final muted = context.text.bodySmall!.copyWith(color: context.rs.inkMuted);
    return RsRow(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Wrap(
                  spacing: RsSpacing.s2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(unit, style: context.text.titleMedium),
                    if (tenant != null)
                      Text(tenant!,
                          style: context.text.bodyMedium!
                              .copyWith(color: context.rs.inkMuted)),
                  ],
                ),
              ),
              const SizedBox(width: RsSpacing.s3),
              Expanded(
                flex: 2,
                child: Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: AmountText(amount)),
              ),
            ],
          ),
          const SizedBox(height: RsSpacing.s1),
          Wrap(
            spacing: RsSpacing.s3,
            runSpacing: RsSpacing.s1,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusChip(status, detail: statusDetail, plain: true),
              if (showPeriod) Text(period, style: muted),
            ],
          ),
        ],
      ),
    );
  }
}
