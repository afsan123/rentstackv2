import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/data/providers.dart';
import 'package:rentstack/design/widgets/bill_card.dart';
import 'package:rentstack/design/widgets/confirm_row.dart';
import 'package:rentstack/design/widgets/rs_button.dart';
import 'package:rentstack/domain/status.dart';

import '../helpers.dart';

void main() {
  Future<ProviderContainer> home(WidgetTester tester) async {
    final c = await pumpApp(tester, location: '/owner/home');
    // A tall screen so every list item is built.
    tester.view.physicalSize = const Size(360, 4000);
    await tester.pumpAndSettle();
    return c;
  }

  Finder confirmButtons() => find.text('Confirm payment');

  testWidgets('shows waiting claims and unpaid units, overdue first',
      (tester) async {
    await home(tester);
    expect(find.byType(ConfirmRow), findsNWidgets(2));
    final cards = tester.widgetList<BillCard>(find.byType(BillCard)).toList();
    expect(cards, isNotEmpty);
    expect(cards.first.status, UiStatus.overdue);
  });

  testWidgets('a month row says the bills are not sent, with no fixed bar',
      (tester) async {
    await home(tester);
    expect(find.text('December 2026 bills'), findsOneWidget);
    expect(find.text('Not sent yet · 10 ready'), findsOneWidget);
    expect(find.text('Send December 2026 bills'), findsNothing);
    // With no bar, the first payment to confirm is the one main button.
    final first = tester.widget<RsButton>(
        find.widgetWithText(RsButton, 'Confirm payment').first);
    expect(first.variant, RsButtonVariant.primary);
  });

  testWidgets('tapping the month row opens the billing run', (tester) async {
    await home(tester);
    await tapOn(tester, find.text('December 2026 bills'));
    expect(find.text('Send bills'), findsOneWidget);
  });

  testWidgets('after sending, the row reports who got it and who has no phone',
      (tester) async {
    final c = await home(tester);
    await c.read(billingRepoProvider).send(DateTime(2026, 12));
    await tester.pumpAndSettle();
    expect(find.text('Sent to 9 · 1 without a phone number'), findsOneWidget);
    expect(find.text('Not sent yet · 10 ready'), findsNothing);
  });

  testWidgets('the Money tab shows the same row, with no fixed bar',
      (tester) async {
    await pumpApp(tester, location: '/owner/money');
    expect(find.text('December 2026 bills'), findsOneWidget);
    expect(find.text('Not sent yet · 10 ready'), findsOneWidget);
    expect(find.text('Send December 2026 bills'), findsNothing);
  });

  testWidgets('undo within 10 seconds leaves no receipt', (tester) async {
    final c = await home(tester);
    final store = c.read(demoStoreProvider);
    final before = store.receipts.length;
    await tapOn(tester, confirmButtons().first);
    expect(find.byType(ConfirmRow), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    await tapOn(tester, find.text('Undo'));
    await tester.pump(const Duration(seconds: 11));
    expect(store.receipts, hasLength(before));
    expect(find.byType(ConfirmRow), findsNWidgets(2));
  });

  testWidgets('after 10 seconds the receipt exists and collected rises',
      (tester) async {
    final c = await home(tester);
    final store = c.read(demoStoreProvider);
    final before = store.receipts.length;
    int collected() => store.bills.fold(0, (s, b) => s + b.paid);
    final paidBefore = collected();
    await tapOn(tester, confirmButtons().first);
    expect(store.receipts, hasLength(before));
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(store.receipts, hasLength(before + 1));
    expect(collected(), greaterThan(paidBefore));
    expect(find.byType(ConfirmRow), findsOneWidget);
  });

  testWidgets('two quick taps create one receipt', (tester) async {
    final c = await home(tester);
    final store = c.read(demoStoreProvider);
    final before = store.receipts.length;
    final button = confirmButtons().first;
    await tester.tap(button);
    await tester.tap(button, warnIfMissed: false);
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(store.receipts, hasLength(before + 1));
  });

  testWidgets('offline disables confirming and says why', (tester) async {
    final c = await home(tester);
    final store = c.read(demoStoreProvider);
    final before = store.receipts.length;
    await offline(tester, c);
    expect(find.text('Needs internet to confirm'), findsNWidgets(2));
    await tester.tap(confirmButtons().first);
    await tester.pump(const Duration(seconds: 11));
    expect(store.receipts, hasLength(before));
  });

  testWidgets('says so when everyone has paid', (tester) async {
    final c = await home(tester);
    final store = c.read(demoStoreProvider);
    for (final claim in List.of(store.claims)) {
      await store.confirmClaim(claim.id);
    }
    for (final bill in List.of(store.bills)) {
      if (bill.owed > 0) {
        final claim = await store.recordCash(bill.id, bill.owed, 'Karim');
        await store.confirmClaim(claim.id);
      }
    }
    await tester.pumpAndSettle();
    expect(find.text('Everyone has paid for November 2026.'), findsOneWidget);
  });

  testWidgets('bill card opens the bill, and a receipt opens from it',
      (tester) async {
    await pumpApp(tester, location: '/bill/bill-2026-11-4B');
    await tapOn(tester, find.textContaining('RS-2026-'));
    expect(find.text('Remaining balance'), findsOneWidget);
  });
}
