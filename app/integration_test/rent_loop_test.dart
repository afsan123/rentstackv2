import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:rentstack/app/app.dart';
import 'package:rentstack/design/widgets/bill_card.dart';
import 'package:rentstack/design/widgets/confirm_row.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('bill, claim, confirm, receipt', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: RentStackApp()));
    await tester.pumpAndSettle();

    Future<void> tap(Finder finder) async {
      if (finder.evaluate().isEmpty) {
        await tester.scrollUntilVisible(finder, 250,
            scrollable: find.byType(Scrollable).hitTestable().first);
      }
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> type(Finder finder, String text) async {
      await tester.enterText(finder, text);
      await tester.pumpAndSettle();
    }

    Future<void> switchTo(String role) async {
      await tap(find.text('More').last);
      await tap(find.text('Switch role'));
      await tap(find.text(role));
    }

    // Sign in as the owner.
    await tap(find.text('English'));
    await tap(find.text('Continue'));
    await type(find.byType(TextField), '01712345678');
    await tap(find.text('Send code'));
    await type(find.byKey(const Key('otp')), '123456');
    await tap(find.text('Verify code'));
    await tap(find.text('Owner or manager'));

    // The owner sends December's bills.
    await tap(find.textContaining('December 2026 bills'));
    await tap(find.text('Send bills'));
    expect(find.text('Sent to 9 tenants.'), findsOneWidget);
    await tap(find.text('Done'));

    // The tenant says they have paid.
    await switchTo('Tenant');
    await tap(find.text("I've paid"));
    await type(find.byKey(const Key('trx')), 'LOOP12345');
    await tap(find.text('Submit claim'));
    expect(find.textContaining('Waiting for owner'), findsWidgets);

    // The owner confirms it; the receipt is written after the undo window.
    await switchTo('Owner or manager');
    await tap(find.text('Home').last);
    final row = find.ancestor(
        of: find.textContaining('LOOP12345'),
        matching: find.byType(ConfirmRow));
    await tester.scrollUntilVisible(row, 250,
        scrollable: find.byType(Scrollable).hitTestable().first);
    await tap(find.descendant(of: row, matching: find.text('Confirm payment')));
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();

    // The tenant has a receipt.
    await switchTo('Tenant');
    await tap(find.text('Bills').last);
    await tap(find.byType(BillCard).first);
    await tap(find.textContaining('RS-2026-'));
    expect(find.text('Remaining balance'), findsOneWidget);
    expect(find.text('LOOP12345'), findsOneWidget);
  });
}
