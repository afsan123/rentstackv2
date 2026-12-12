import '../../domain/models.dart';
import 'demo_store.dart';

const demoTenancyId = 't-4B';
const demoStaffName = 'Karim';

/// Rahman Villa: four floors, three units each, ten occupied.
/// November is billed; December is waiting to be sent.
void seedDemo(DemoStore store) {
  store.buildings.add(const Building(
      id: 'b1', name: 'Rahman Villa', area: 'Uttara Sector 7'));

  const vacant = {'1C', '3A'};
  for (var floor = 1; floor <= 4; floor++) {
    for (final letter in ['A', 'B', 'C']) {
      final code = '$floor$letter';
      store.units.add(Unit(
        id: 'u-$code',
        buildingId: 'b1',
        code: code,
        floor: floor,
        rent: code == '4B' ? 2800000 : 1600000 + floor * 200000,
        occupancy:
            vacant.contains(code) ? Occupancy.vacant : Occupancy.occupied,
      ));
    }
  }

  const tenants = {
    '1A': ('Salma Akter', '+8801711000001'),
    '1B': ('Jahid Hasan', '+8801811000002'),
    '2A': ('Nasrin Sultana', '+8801911000003'),
    '2B': ('Tanvir Ahmed', '+8801611000004'),
    '2C': ('Abdul Mannan', null),
    '3B': ('Farhana Islam', '+8801511000006'),
    '3C': ('Mizanur Rahman', '+8801311000007'),
    '4A': ('Rokeya Begum', '+8801411000008'),
    '4B': ('Rahman Chowdhury', '+8801712345678'),
    '4C': ('Imran Kabir', '+8801812000010'),
  };
  for (final entry in tenants.entries) {
    final unit = store.units.firstWhere((u) => u.code == entry.key);
    store.tenancies.add(Tenancy(
      id: 't-${entry.key}',
      unitId: unit.id,
      tenantName: entry.value.$1,
      phone: entry.value.$2,
      rent: unit.rent,
      serviceCharge: 50000,
    ));
  }

  final nov = DateTime(2026, 11);
  const overdue = {'1B', '2A'};
  const waiting = {'3B': 'BFK3M8Q1ZT', '4C': '73KD9PLQ'};
  var n = 0;
  for (final t in store.tenancies) {
    final code = t.id.substring(2);
    final bill = Bill(
      id: 'bill-2026-11-$code',
      tenancyId: t.id,
      period: nov,
      dueDate: DateTime(2026, 12, t.dueDay),
      items: [
        BillItem(BillItemKind.rent, t.rent),
        BillItem(BillItemKind.serviceCharge, t.serviceCharge),
      ],
      sentAt: DateTime(2026, 11, 28),
    );
    if (overdue.contains(code)) {
      store.bills.add(bill);
      continue;
    }
    n++;
    final trx = waiting[code];
    final claim = Claim(
      id: 'claim-seed-$code',
      billId: bill.id,
      input: ClaimInput(
        channel: code == '4C' ? PayChannel.nagad : PayChannel.bkash,
        amount: bill.total,
        trxId: trx ?? 'SEED${'$n'.padLeft(6, '0')}',
      ),
      submittedAt: DateTime(2026, 12, trx == null ? 3 : 8, 18, n),
      state: trx == null ? ClaimState.confirmed : ClaimState.submitted,
    );
    store.claims.add(claim);
    if (trx != null) {
      store.bills.add(bill);
      continue;
    }
    store.bills.add(bill.copyWith(paid: bill.total));
    store.receipts.add(Receipt(
      number: store.nextReceiptNumber(),
      billId: bill.id,
      claimId: claim.id,
      amount: bill.total,
      paidOn: claim.submittedAt,
      channel: claim.input.channel,
      trxId: claim.input.trxId,
      remaining: 0,
    ));
  }

  store.issues.addAll([
    Issue(
        id: 'issue-1',
        unitId: 'u-4B',
        category: IssueCategory.water,
        note: 'Kitchen tap is leaking',
        reportedAt: DateTime(2026, 12, 8, 20),
        state: IssueState.assigned),
    Issue(
        id: 'issue-2',
        unitId: 'u-2A',
        category: IssueCategory.electricity,
        note: 'Stair light is out',
        reportedAt: DateTime(2026, 12, 9, 8)),
    Issue(
        id: 'issue-3',
        unitId: 'u-1A',
        category: IssueCategory.lift,
        reportedAt: DateTime(2026, 12, 2),
        state: IssueState.done),
  ]);
}
