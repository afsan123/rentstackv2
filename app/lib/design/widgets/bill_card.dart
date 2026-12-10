import 'package:flutter/material.dart';

import '../../domain/status.dart';
import '../theme.dart';
import 'amount_text.dart';
import 'rs_card.dart';
import 'status_chip.dart';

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
  });

  final String unit;
  final String? tenant;
  final String period;
  final Poisha amount;
  final UiStatus status;
  final String? statusDetail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final muted = context.text.bodyMedium!.copyWith(color: context.rs.inkMuted);
    return RsCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(unit, style: context.text.titleMedium),
                    if (tenant != null) Text(tenant!, style: muted),
                    Text(period, style: muted),
                  ],
                ),
              ),
              const SizedBox(width: RsSpacing.s3),
              Flexible(flex: 2, child: AmountText(amount, size: AmountSize.title)),
            ],
          ),
          const SizedBox(height: RsSpacing.s2),
          StatusChip(status, detail: statusDetail),
        ],
      ),
    );
  }
}
