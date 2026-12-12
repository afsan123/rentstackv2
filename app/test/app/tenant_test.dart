import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/app/settings.dart';
import 'package:rentstack/data/providers.dart';
import 'package:rentstack/design/widgets/bill_card.dart';
import 'package:rentstack/domain/models.dart';

import '../helpers.dart';

void main() {
  Future<ProviderContainer> tenant(WidgetTester tester, String location) async {
    final c = await pumpApp(tester, location: location);
    tester.view.physicalSize = const Size(360, 3000);
    await tester.pumpAndSettle();
    return c;
  }

  Future<Bill> sendDecember(WidgetTester tester, ProviderContainer c) async {
    final store = c.read(demoStoreProvider);
    await store.send(DateTime(2026, 12));
    await tester.pumpAndSettle();
    return store.bills.firstWhere(
        (b) => b.tenancyId == 't-4B' && b.period == DateTime(2026, 12));
  }

  testWidgets('home shows the amount owed before any other text',
      (tester) async {
    final c = await tenant(tester, '/tenant/home');
    await sendDecember(tester, c);
    final amount = tester.getTopLeft(find.text('৳ 28,500').first).dy;
    for (final other in ['You owe', 'How to pay']) {
      expect(amount, lessThan(tester.getTopLeft(find.text(other)).dy),
          reason: other);
    }
  });

  testWidgets('says so when nothing is owed', (tester) async {
    await tenant(tester, '/tenant/home');
    expect(find.text('You owe nothing right now.'), findsOneWidget);
    expect(find.text("I've paid"), findsNothing);
  });

  testWidgets('with nothing owed, the last receipt is one tap away',
      (tester) async {
    await tenant(tester, '/tenant/home');
    await tapOn(tester, find.text('Last receipt'));
    expect(find.text('Remaining balance'), findsOneWidget);
  });

  testWidgets('a claim shows as waiting and gives no receipt', (tester) async {
    final c = await tenant(tester, '/tenant/home');
    final bill = await sendDecember(tester, c);
    await tapOn(tester, find.text("I've paid"));
    await tester.enterText(find.byKey(const Key('trx')), 'NEW123XYZ');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Submit claim'));
    expect(find.textContaining('Waiting for owner'), findsWidgets);
    expect(find.text("I've paid"), findsNothing);
    final store = c.read(demoStoreProvider);
    expect(store.receipts.where((r) => r.billId == bill.id), isEmpty);
  });

  testWidgets('a used TrxID is explained on the form', (tester) async {
    final c = await tenant(tester, '/tenant/home');
    await sendDecember(tester, c);
    await tapOn(tester, find.text("I've paid"));
    await tester.enterText(find.byKey(const Key('trx')), 'BFK3M8Q1ZT');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Submit claim'));
    expect(find.textContaining('already submitted'), findsOneWidget);
  });

  testWidgets('a rejected claim shows the reason', (tester) async {
    final c = await tenant(tester, '/tenant/home');
    final bill = await sendDecember(tester, c);
    final store = c.read(demoStoreProvider);
    final claim = await store.submitClaim(
        bill.id,
        const ClaimInput(
            channel: PayChannel.bkash, amount: 2850000, trxId: 'ZZZ999'));
    await store.rejectClaim(claim.id, 'Not in my bKash');
    await tester.pumpAndSettle();
    await tapOn(tester, find.byType(BillCard).first);
    expect(find.textContaining('Not in my bKash'), findsOneWidget);
  });

  testWidgets('tenant sees only their own bills and issues', (tester) async {
    await tenant(tester, '/tenant/bills');
    final cards = tester.widgetList<BillCard>(find.byType(BillCard));
    expect(cards.map((b) => b.unit).toSet(), {'Unit 4B'});
    await tapOn(tester, find.text('Issues').last);
    expect(find.textContaining('Unit 4B'), findsOneWidget);
    expect(find.textContaining('Unit 2A'), findsNothing);
  });

  testWidgets("another unit's bill cannot be opened", (tester) async {
    await pumpApp(tester,
        location: '/bill/bill-2026-11-1B', role: Role.tenant);
    expect(find.text('Jahid Hasan'), findsNothing);
    expect(find.textContaining('Couldn\'t load'), findsOneWidget);
  });
}
