import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/core/money.dart';
import 'package:rentstack/data/providers.dart';
import 'package:rentstack/design/widgets/unit_grid.dart';
import 'package:rentstack/domain/models.dart';
import 'package:rentstack/domain/repositories.dart';
import 'package:rentstack/domain/status.dart';

import '../helpers.dart';

void main() {
  Future<ProviderContainer> tall(WidgetTester tester, String location) async {
    final c = await pumpApp(tester, location: location);
    tester.view.physicalSize = const Size(360, 4000);
    await tester.pumpAndSettle();
    return c;
  }

  UiStatus tile(WidgetTester tester, String code) {
    final grid = tester.widget<UnitGrid>(find.byType(UnitGrid));
    return grid.floors
        .expand((f) => f.units)
        .firstWhere((u) => u.$1 == code)
        .$2;
  }

  testWidgets('units grid toggles between payment and occupancy',
      (tester) async {
    await tall(tester, '/owner/units');
    expect(tile(tester, '1B'), UiStatus.overdue);
    expect(tile(tester, '1C'), UiStatus.vacant);
    await tapOn(tester, find.text('Occupancy'));
    expect(tile(tester, '1B'), UiStatus.occupied);
  });

  testWidgets('tapping a unit opens its sheet', (tester) async {
    await tall(tester, '/owner/units');
    await tapOn(tester, find.text('4B'));
    expect(find.text('Rahman Chowdhury'), findsOneWidget);
    expect(find.text('Edit tenant'), findsOneWidget);
  });

  testWidgets('billing run previews first, then names who has no phone',
      (tester) async {
    final c = await tall(tester, '/billing-run');
    final store = c.read(demoStoreProvider);
    final before = store.bills.length;
    expect(find.textContaining('10 bills'), findsOneWidget);
    expect(store.bills, hasLength(before));
    await tapOn(tester, find.text('Send bills'));
    expect(store.bills, hasLength(before + 10));
    expect(find.text('Sent to 9 tenants.'), findsOneWidget);
    expect(find.textContaining('Abdul Mannan'), findsOneWidget);
    await tapOn(tester, find.text('Add now'));
    expect(find.byKey(const Key('tenantName')), findsOneWidget);
  });

  testWidgets('billing run says when some messages could not be sent',
      (tester) async {
    await pumpApp(tester, location: '/billing-run', overrides: [
      billingRepoProvider.overrideWith(
          (ref) => _FailedDelivery(ref.watch(demoStoreProvider))),
    ]);
    tester.view.physicalSize = const Size(360, 4000);
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Send bills'));
    expect(
        find.text(
            'The bills were created, but some messages could not be sent. They will be tried again.'),
        findsOneWidget);
  });

  testWidgets('an adjustment adds a line without editing the others',
      (tester) async {
    final c = await tall(tester, '/bill/bill-2026-11-1B');
    final store = c.read(demoStoreProvider);
    final before = store.bills.firstWhere((b) => b.id == 'bill-2026-11-1B');
    await tapOn(tester, find.text('Add adjustment'));
    await tester.enterText(find.byKey(const Key('adjLabel')), 'Gas repair');
    await tester.enterText(find.byKey(const Key('adjAmount')), '৫০০');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Save adjustment'));
    final after = store.bills.firstWhere((b) => b.id == before.id);
    expect(after.items, hasLength(before.items.length + 1));
    expect(after.total, before.total + 50000);
    expect(find.text('Gas repair'), findsOneWidget);
    expect(find.text('Rent'), findsOneWidget);
  });

  testWidgets('a tenant with a bad phone number is not saved silently',
      (tester) async {
    final c = await tall(tester, '/tenancy/u-2C');
    await tester.enterText(find.byKey(const Key('phone')), '0171');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Save tenant'));
    expect(find.byKey(const Key('tenantName')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('phone')), '01712000999');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Save tenant'));
    final store = c.read(demoStoreProvider);
    expect(store.tenancies.firstWhere((t) => t.unitId == 'u-2C').phone,
        '+8801712000999');
  });

  testWidgets('monthly report totals equal the sum of its rows',
      (tester) async {
    final c = await tall(tester, '/report');
    final store = c.read(demoStoreProvider);
    final billed = store.bills.fold(0, (s, b) => s + b.total);
    final collected = store.bills.fold(0, (s, b) => s + b.paid);
    Finder inside(String key, int amount) => find.descendant(
        of: find.byKey(Key(key)),
        matching: find.text(formatTaka(amount).text));
    expect(inside('total-billed', billed), findsOneWidget);
    expect(inside('total-collected', collected), findsOneWidget);
  });

  testWidgets('settings switch language and reset demo data', (tester) async {
    final c = await tall(tester, '/owner/more');
    final store = c.read(demoStoreProvider);
    await store.report('u-1A', store.issues.first.category, null, null);
    await tapOn(tester, find.text('Reset demo data'));
    expect(store.issues, hasLength(3));
    await tapOn(tester, find.text('বাংলা'));
    expect(find.text('ভাষা'), findsOneWidget);
  });
}

/// The demo repository, except that delivery always reports a failure.
class _FailedDelivery implements BillingRepository {
  _FailedDelivery(this._inner);
  final BillingRepository _inner;

  @override
  Stream<List<Bill>> watchBills({DateTime? period, String? tenancyId}) =>
      _inner.watchBills(period: period, tenancyId: tenancyId);
  @override
  Future<BillingPreview> preview(DateTime period) => _inner.preview(period);
  @override
  Future<BillingResult> send(DateTime period) async {
    final r = await _inner.send(period);
    return BillingResult(r.sent, r.missingPhone, deliveryFailed: true);
  }

  @override
  Future<void> addAdjustment(String billId, String label, Poisha amount) =>
      _inner.addAdjustment(billId, label, amount);
}
