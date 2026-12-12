import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/design/widgets/claim_sheet.dart';
import 'package:rentstack/design/widgets/confirm_row.dart';
import 'package:rentstack/design/widgets/phone_field.dart';
import 'package:rentstack/design/widgets/receipt_card.dart';
import 'package:rentstack/design/widgets/sync_banner.dart';
import 'package:rentstack/domain/models.dart';

import '../helpers.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

final receipt = Receipt(
  number: 'RS-2026-0012',
  billId: 'b1',
  claimId: 'c1',
  amount: 2850000,
  paidOn: DateTime(2026, 12, 9),
  channel: PayChannel.bkash,
  trxId: 'BFK7Q2M9XA',
  remaining: 0,
);

void main() {
  Widget sheet(ValueChanged<ClaimInput> onSubmit) => ClaimSheet(
      amountDue: 2850000, channels: PayChannel.values, onSubmit: onSubmit);

  testWidgets('cash asks who was paid instead of a TrxID', (tester) async {
    await pumpHost(tester, sheet((_) {}));
    expect(find.byKey(const Key('trx')), findsOneWidget);
    await tapText(tester, 'Cash');
    expect(find.byKey(const Key('trx')), findsNothing);
    expect(find.byKey(const Key('paidTo')), findsOneWidget);
  });

  testWidgets('Bangla digits are accepted and TrxID is normalised',
      (tester) async {
    ClaimInput? sent;
    await pumpHost(tester, sheet((v) => sent = v));
    await tester.enterText(find.byKey(const Key('trx')), ' bfk৭q২m৯xa ');
    await tester.enterText(find.byKey(const Key('amount')), '২০,০০০');
    await tapText(tester, 'Submit claim');
    expect(sent!.amount, 2000000);
    expect(sent!.trxId, 'BFK7Q2M9XA');
    expect(sent!.channel, PayChannel.bkash);
  });

  testWidgets('missing TrxID blocks submit and says how to fix it',
      (tester) async {
    var calls = 0;
    await pumpHost(tester, sheet((_) => calls++));
    await tapText(tester, 'Submit claim');
    expect(calls, 0);
    expect(find.textContaining('Enter the TrxID'), findsOneWidget);
  });

  testWidgets('zero amount blocks submit', (tester) async {
    var calls = 0;
    await pumpHost(tester, sheet((_) => calls++));
    await tester.enterText(find.byKey(const Key('trx')), 'ABC123');
    await tester.enterText(find.byKey(const Key('amount')), '0');
    await tapText(tester, 'Submit claim');
    expect(calls, 0);
  });

  testWidgets('phone field reports E.164 or null', (tester) async {
    String? value = 'unset';
    await pumpHost(tester, PhoneField(onChanged: (v) => value = v));
    await tester.enterText(find.byType(TextField), '০১৭১২৩৪৫৬৭৮');
    expect(value, '+8801712345678');
    await tester.enterText(find.byType(TextField), '0171');
    expect(value, isNull);
  });

  Widget row(
          {Poisha amount = 2000000,
          VoidCallback? onConfirm,
          ValueChanged<String>? onReject}) =>
      ConfirmRow(
        unit: '4B',
        tenant: 'Rahman',
        claim: ClaimInput(
            channel: PayChannel.bkash, trxId: 'BFK7Q2M9XA', amount: amount),
        time: DateTime(2026, 12, 9, 9, 15),
        billAmount: 2850000,
        onConfirm: onConfirm ?? () {},
        onReject: onReject ?? (_) {},
      );

  testWidgets('partial claim shows what stays due', (tester) async {
    await pumpHost(tester, row());
    expect(find.textContaining('৳ 8,500'), findsOneWidget);
    expect(find.textContaining('BFK7Q2M9XA'), findsOneWidget);
  });

  testWidgets('rejecting needs a reason', (tester) async {
    String? reason;
    await pumpHost(tester, row(onReject: (r) => reason = r));
    await tapText(tester, "Doesn't match");
    await tapText(tester, 'Send reason');
    expect(reason, isNull);
    await tester.enterText(find.byKey(const Key('reason')), 'Not in my bKash');
    await tapText(tester, 'Send reason');
    expect(reason, 'Not in my bKash');
  });

  testWidgets('confirm without a handler is disabled with a reason',
      (tester) async {
    await pumpHost(
        tester,
        ConfirmRow(
          unit: '4B',
          tenant: 'Rahman',
          claim: const ClaimInput(channel: PayChannel.cash, amount: 100),
          time: DateTime(2026, 12, 9),
          onConfirm: null,
          onReject: (_) {},
          disabledReason: 'Needs internet to confirm',
        ));
    expect(find.text('Needs internet to confirm'), findsOneWidget);
  });

  testWidgets('everything fits Bangla at 200%', (tester) async {
    await pumpHost(
      tester,
      Column(children: [
        sheet((_) {}),
        row(),
        PhoneField(onChanged: (_) {}),
        ReceiptCard(receipt: receipt, unit: '4B', building: 'রহমান ভিলা'),
        SyncBanner(state: SyncState.failed, count: 12, onRetry: () {}),
        const SyncBanner(state: SyncState.offline, count: 3),
      ]),
      lang: 'bn',
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
