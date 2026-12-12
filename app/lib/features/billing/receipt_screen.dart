import 'package:flutter/material.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../design/theme.dart';
import '../../design/widgets/receipt_card.dart';

class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen({super.key, required this.number});

  final String number;

  @override
  Widget build(BuildContext context) => DataView((context, data) {
        final receipt =
            data.receipts.where((r) => r.number == number).firstOrNull;
        if (receipt == null) {
          return RsPage(
              title: context.l10n.receipt,
              children: [Note(context.l10n.loadError)]);
        }
        final unit = data.unitOfBill(data.bill(receipt.billId));
        return RsPage(
          title: context.l10n.receipt,
          children: [
            ReceiptCard(
                receipt: receipt,
                unit: unit.code,
                building: data.buildingOf(unit).name),
          ],
        );
      });
}
