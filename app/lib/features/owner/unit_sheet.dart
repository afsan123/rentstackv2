import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../core/phone.dart';
import '../../design/theme.dart';
import '../../design/widgets/amount_text.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/status_chip.dart';
import '../../domain/models.dart';
import '../../domain/status.dart';

UiStatus occupancyStatus(Occupancy o) => switch (o) {
      Occupancy.occupied => UiStatus.occupied,
      Occupancy.vacant => UiStatus.vacant,
      Occupancy.noticeGiven => UiStatus.noticeGiven,
      Occupancy.underRepair => UiStatus.underRepair,
    };

Future<void> showUnitSheet(BuildContext context, AppData data, Unit unit) {
  final router = GoRouter.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (context) {
      final l = context.l10n;
      final tenancy = data.tenancyOfUnit(unit.id);
      final bill =
          tenancy == null ? null : data.billsOf(tenancy.id).firstOrNull;
      void open(String path) {
        Navigator.pop(context);
        router.push(path);
      }

      return SingleChildScrollView(
        padding: const EdgeInsets.all(RsSpacing.s4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.unitCode(unit.code), style: context.text.titleLarge),
            const SizedBox(height: RsSpacing.s2),
            StatusChip(occupancyStatus(unit.occupancy)),
            const SizedBox(height: RsSpacing.s3),
            if (tenancy == null)
              Note(l.noTenant)
            else ...[
              Text(tenancy.tenantName, style: context.text.titleMedium),
              if (tenancy.phone != null) Note(displayPhone(tenancy.phone!)),
            ],
            const SizedBox(height: RsSpacing.s3),
            Note(l.monthlyRent),
            AmountText(tenancy?.rent ?? unit.rent, size: AmountSize.title),
            const SizedBox(height: RsSpacing.s4),
            RsButton(
              label: tenancy == null ? l.addTenant : l.editTenant,
              variant: RsButtonVariant.primary,
              block: true,
              onPressed: () => open('/tenancy/${unit.id}'),
            ),
            if (bill != null) ...[
              const SizedBox(height: RsSpacing.s2),
              RsButton(
                  label: l.openBill,
                  block: true,
                  onPressed: () => open('/bill/${bill.id}')),
            ],
          ],
        ),
      );
    },
  );
}
