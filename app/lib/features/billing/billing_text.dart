import 'package:flutter/widgets.dart';

import '../../app/app_data.dart';
import '../../design/format.dart';
import '../../design/theme.dart';
import '../../design/widgets/amount_text.dart';
import '../../design/widgets/bill_card.dart';
import '../../domain/models.dart';
import '../../domain/status.dart';

/// "November 2026 · Due 5 Dec 2026"
String billPeriodLabel(BuildContext context, Bill bill) => context.l10n
    .billPeriod(formatMonth(context, bill.period),
        formatDate(context, bill.dueDate));

String itemLabel(BuildContext context, BillItem item) => switch (item.kind) {
      BillItemKind.rent => context.l10n.rent,
      BillItemKind.serviceCharge => context.l10n.serviceCharge,
      BillItemKind.adjustment => item.note ?? context.l10n.adjustment,
    };

/// A bill as it appears in any list. Shows what is owed, or the total once paid.
Widget billCardFor(BuildContext context, AppData data, Bill bill,
    {bool showTenant = true, bool showPeriod = true, VoidCallback? onTap}) {
  final status = data.status(bill);
  final unit = data.unitOfBill(bill);
  final days = data.today.difference(bill.dueDate).inDays;
  return BillCard(
    unit: context.l10n.unitCode(unit.code),
    tenant: showTenant ? data.tenancyOfBill(bill).tenantName : null,
    period: billPeriodLabel(context, bill),
    amount: status == UiStatus.paid ? bill.total : bill.owed,
    status: status,
    statusDetail: status == UiStatus.overdue
        ? localDigits(context, context.l10n.daysLate(days))
        : null,
    onTap: onTap,
    showPeriod: showPeriod,
  );
}

/// Numbers inside sentences follow the user's digit setting.
String localDigits(BuildContext context, String s) =>
    DigitScope.of(context) == DigitStyle.bangla ? toBanglaDigits(s) : s;
