import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/core/clock.dart';
import 'package:rentstack/data/demo/demo_store.dart';
import 'package:rentstack/domain/models.dart';
import 'package:rentstack/domain/repositories.dart';
import 'package:rentstack/domain/status.dart';

void main() {
  late DemoStore store;
  final nov = DateTime(2026, 11);
  final dec = DateTime(2026, 12);

  setUp(() => store = DemoStore.seeded(() => demoToday));
  tearDown(() => store.dispose());

  Future<List<Bill>> bills({DateTime? period}) =>
      store.watchBills(period: period).first;
  Future<List<Claim>> claims() => store.watchClaims().first;
  Future<List<Receipt>> receipts(String billId) =>
      store.watchReceipts(billId: billId).first;
  Future<Bill> bill(String id) async =>
      (await bills()).firstWhere((b) => b.id == id);

  /// The December bill for unit 4B: 28,500 taka.
  Future<Bill> december4B() async {
    await store.send(dec);
    return (await bills(period: dec))
        .firstWhere((b) => b.tenancyId == 't-4B');
  }

  ClaimInput bkash(Poisha amount, [String trx = 'BFK7Q2M9XA']) =>
      ClaimInput(channel: PayChannel.bkash, amount: amount, trxId: trx);

  Future<UiStatus> statusOf(String billId, [DateTime? today]) async =>
      billStatus(await bill(billId), await claims(), today ?? demoToday);

  test('seed matches the demo building', () async {
    final units = await store.watchUnits().first;
    expect(units, hasLength(12));
    expect(units.where((u) => u.occupancy == Occupancy.vacant), hasLength(2));
    final tenancies = await store.watchTenancies().first;
    expect(tenancies.where((t) => t.phone == null), hasLength(1));
    final all = await claims();
    expect(all.where((c) => c.state == ClaimState.submitted), hasLength(2));
    final statuses = [
      for (final b in await bills(period: nov))
        billStatus(b, all, demoToday)
    ];
    expect(statuses.where((s) => s == UiStatus.overdue), hasLength(2));
    expect(await bills(period: dec), isEmpty);
    expect((await december4B()).total, 2850000);
  });

  test('confirming a full claim pays the bill', () async {
    final b = await december4B();
    final claim = await store.submitClaim(b.id, bkash(2850000));
    final receipt = await store.confirmClaim(claim.id);
    expect(receipt.remaining, 0);
    expect(await statusOf(b.id), UiStatus.paid);
  });

  test('part payment leaves the rest due', () async {
    final b = await december4B();
    final claim = await store.submitClaim(b.id, bkash(2000000));
    expect((await store.confirmClaim(claim.id)).remaining, 850000);
    expect(await statusOf(b.id), UiStatus.partial);
  });

  test('overpayment becomes an advance used on the next bill', () async {
    final b = await december4B();
    final claim = await store.submitClaim(b.id, bkash(3350000));
    expect((await store.confirmClaim(claim.id)).remaining, -500000);
    expect(await statusOf(b.id), UiStatus.paid);
    final jan = DateTime(2027, 1);
    await store.send(jan);
    final next =
        (await bills(period: jan)).firstWhere((x) => x.tenancyId == 't-4B');
    expect(next.paid, 500000);
  });

  test('confirming twice creates one receipt', () async {
    final b = await december4B();
    final claim = await store.submitClaim(b.id, bkash(2850000));
    final both = await Future.wait(
        [store.confirmClaim(claim.id), store.confirmClaim(claim.id)]);
    expect(both[0].number, both[1].number);
    expect(await receipts(b.id), hasLength(1));
    expect((await bill(b.id)).paid, 2850000);
  });

  test('a TrxID cannot be used twice, unless the first was rejected',
      () async {
    final b = await december4B();
    final first = await store.submitClaim(b.id, bkash(100, 'ABC123'));
    await expectLater(store.submitClaim(b.id, bkash(100, 'abc123')),
        throwsA(isA<DuplicateTrxException>()));
    await store.rejectClaim(first.id, 'Wrong amount');
    await store.submitClaim(b.id, bkash(100, 'ABC123'));
  });

  test('no receipt before confirmation', () async {
    final b = await december4B();
    final claim = await store.submitClaim(b.id, bkash(2850000));
    expect(await receipts(b.id), isEmpty);
    await store.rejectClaim(claim.id, 'Not in my statement');
    expect(await receipts(b.id), isEmpty);
    await expectLater(
        store.confirmClaim(claim.id), throwsA(isA<StateError>()));
  });

  test('a submitted claim shows waiting, even past the due date', () async {
    final b = await december4B();
    await store.submitClaim(b.id, bkash(2850000));
    expect(await statusOf(b.id, DateTime(2027, 2)), UiStatus.waiting);
  });

  test('cash recorded by staff still waits for the owner', () async {
    final b = await december4B();
    final claim = await store.recordCash(b.id, 2850000, 'Karim');
    expect(claim.state, ClaimState.submitted);
    expect(await receipts(b.id), isEmpty);
  });

  test('billing run names the tenant without a phone, once', () async {
    final preview = await store.preview(dec);
    expect(preview.lines, hasLength(10));
    final result = await store.send(dec);
    expect(result.sent, 9);
    expect(result.missingPhone.map((t) => t.unitId), ['u-2C']);
    final again = await store.send(dec);
    expect(again.sent, 0);
    expect(await bills(period: dec), hasLength(10));
  });

  test('an adjustment adds a line and keeps the original', () async {
    final b = await december4B();
    await store.addAdjustment(b.id, 'Gas repair', 50000);
    final after = await bill(b.id);
    expect(after.items.length, b.items.length + 1);
    expect(after.items.first.amount, b.items.first.amount);
    expect(after.total, b.total + 50000);
  });

  test('a discount on a paid bill is kept as an advance', () async {
    final b = await december4B();
    final claim = await store.submitClaim(b.id, bkash(2850000));
    await store.confirmClaim(claim.id);
    await store.addAdjustment(b.id, 'Repair you paid for', -50000);
    final after = await bill(b.id);
    expect(after.total, 2800000);
    expect(after.paid, 2800000);
    final tenancy = (await store.watchTenancies().first)
        .firstWhere((t) => t.id == 't-4B');
    expect(tenancy.advance, 50000);
  });

  test('creating a building adds floors times units', () async {
    final id = await store.createBuilding('Test', 'Uttara', 4, 3, 1500000);
    final units = await store.watchUnits(buildingId: id).first;
    expect(units, hasLength(12));
    expect(units.map((u) => u.code), containsAll(['1A', '4C']));
  });

  test('offline staff work is counted until reconnect', () async {
    store.setOffline(true);
    await store.report('u-1A', IssueCategory.water, null, null);
    expect(await store.watchQueued().first, 1);
    store.setOffline(false);
    expect(await store.watchQueued().first, 0);
  });

  test('watchers receive updates', () async {
    final seen = <int>[];
    final sub = store.watchIssues().listen((l) => seen.add(l.length));
    await pumpEventQueue();
    await store.report('u-1A', IssueCategory.water, null, null);
    await pumpEventQueue();
    expect(seen, [3, 4]);
    await sub.cancel();
  });
}
