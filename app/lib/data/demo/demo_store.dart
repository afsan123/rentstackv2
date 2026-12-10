import 'dart:async';

import '../../domain/models.dart';
import '../../domain/repositories.dart';
import 'demo_seed.dart';

/// In-memory backend for the demo. The money rules here are the ones the
/// Postgres functions must reproduce.
class DemoStore
    implements
        PropertyRepository,
        BillingRepository,
        PaymentRepository,
        IssueRepository {
  DemoStore(this.now);

  factory DemoStore.seeded(DateTime Function() now) {
    final store = DemoStore(now);
    seedDemo(store);
    return store;
  }

  final DateTime Function() now;
  final buildings = <Building>[];
  final units = <Unit>[];
  final tenancies = <Tenancy>[];
  final bills = <Bill>[];
  final claims = <Claim>[];
  final receipts = <Receipt>[];
  final issues = <Issue>[];

  final _changes = StreamController<void>.broadcast();
  int _ids = 0;
  int _receiptCount = 0;
  bool _offline = false;
  int _queued = 0;

  String _id(String prefix) => '$prefix-${++_ids}';
  String nextReceiptNumber() =>
      'RS-${now().year}-${'${++_receiptCount}'.padLeft(4, '0')}';

  void dispose() => _changes.close();

  void reset() {
    for (final list in <List<Object>>[
      buildings, units, tenancies, bills, claims, receipts, issues //
    ]) {
      list.clear();
    }
    _ids = 0;
    _receiptCount = 0;
    _queued = 0;
    seedDemo(this);
    _notify();
  }

  void _notify() => _changes.add(null);

  Stream<T> _watch<T>(T Function() read) => Stream.multi((controller) {
        controller.add(read());
        final sub = _changes.stream.listen((_) => controller.add(read()),
            onDone: controller.close);
        controller.onCancel = sub.cancel;
      });

  // Offline simulation: staff work is counted until the phone reconnects.

  void setOffline(bool value) {
    _offline = value;
    if (!value) _queued = 0;
    _notify();
  }

  Stream<int> watchQueued() => _watch(() => _queued);

  void _staffAction() {
    if (_offline) _queued++;
  }

  // Property

  @override
  Stream<List<Building>> watchBuildings() => _watch(() => List.of(buildings));

  @override
  Stream<List<Unit>> watchUnits({String? buildingId}) => _watch(() => [
        for (final u in units)
          if (buildingId == null || u.buildingId == buildingId) u
      ]);

  @override
  Stream<List<Tenancy>> watchTenancies() => _watch(() => List.of(tenancies));

  @override
  Stream<Tenancy?> watchTenancy(String unitId) =>
      _watch(() => tenancies.where((t) => t.unitId == unitId).firstOrNull);

  @override
  Future<String> createBuilding(String name, String area, int floors,
      int unitsPerFloor, Poisha defaultRent,
      {Map<String, Poisha> rents = const {}}) async {
    final id = _id('building');
    buildings.add(Building(id: id, name: name, area: area));
    for (var floor = 1; floor <= floors; floor++) {
      for (var i = 0; i < unitsPerFloor; i++) {
        final code = '$floor${String.fromCharCode(65 + i)}';
        units.add(Unit(
          id: '$id-$code',
          buildingId: id,
          code: code,
          floor: floor,
          rent: rents[code] ?? defaultRent,
          occupancy: Occupancy.vacant,
        ));
      }
    }
    _notify();
    return id;
  }

  void _updateUnit(String id, Unit Function(Unit) change) {
    final i = units.indexWhere((u) => u.id == id);
    units[i] = change(units[i]);
  }

  @override
  Future<void> updateUnitRent(String unitId, Poisha rent) async {
    _updateUnit(unitId, (u) => u.copyWith(rent: rent));
    _notify();
  }

  @override
  Future<void> saveTenancy(Tenancy tenancy) async {
    final i = tenancies.indexWhere((t) => t.unitId == tenancy.unitId);
    if (i >= 0) {
      tenancies[i] = tenancy.copyWith(id: tenancies[i].id);
    } else {
      tenancies.add(tenancy.copyWith(id: _id('tenancy')));
    }
    _updateUnit(
        tenancy.unitId, (u) => u.copyWith(occupancy: Occupancy.occupied));
    _notify();
  }

  // Billing

  @override
  Stream<List<Bill>> watchBills({DateTime? period, String? tenancyId}) =>
      _watch(() => [
            for (final b in bills)
              if ((period == null || b.period == period) &&
                  (tenancyId == null || b.tenancyId == tenancyId))
                b
          ]);

  List<Tenancy> _unbilled(DateTime period) => [
        for (final t in tenancies)
          if (!bills.any((b) => b.tenancyId == t.id && b.period == period)) t
      ];

  @override
  Future<BillingPreview> preview(DateTime period) async => BillingPreview(
      period, [for (final t in _unbilled(period)) (t, t.rent + t.serviceCharge)]);

  @override
  Future<BillingResult> send(DateTime period) async {
    var sent = 0;
    final missing = <Tenancy>[];
    for (final t in _unbilled(period)) {
      final total = t.rent + t.serviceCharge;
      final fromAdvance = t.advance < total ? t.advance : total;
      bills.add(Bill(
        id: _id('bill'),
        tenancyId: t.id,
        period: period,
        dueDate: DateTime(period.year, period.month + 1, t.dueDay),
        items: [
          BillItem(BillItemKind.rent, t.rent),
          if (t.serviceCharge > 0)
            BillItem(BillItemKind.serviceCharge, t.serviceCharge),
        ],
        paid: fromAdvance,
        sentAt: now(),
      ));
      if (fromAdvance > 0) {
        _setAdvance(t.id, t.advance - fromAdvance);
      }
      t.phone == null ? missing.add(t) : sent++;
    }
    _notify();
    return BillingResult(sent, missing);
  }

  void _setAdvance(String tenancyId, Poisha advance) {
    final i = tenancies.indexWhere((t) => t.id == tenancyId);
    tenancies[i] = tenancies[i].copyWith(advance: advance);
  }

  @override
  Future<void> addAdjustment(String billId, String label, Poisha amount) async {
    final i = bills.indexWhere((b) => b.id == billId);
    final bill = bills[i].copyWith(items: [
      ...bills[i].items,
      BillItem(BillItemKind.adjustment, amount, note: label),
    ]);
    final excess = bill.paid - bill.total;
    if (excess > 0) {
      // A discount after payment: the tenant's extra is held, not lost.
      final t = tenancies.firstWhere((t) => t.id == bill.tenancyId);
      _setAdvance(t.id, t.advance + excess);
      bills[i] = bill.copyWith(paid: bill.total);
    } else {
      bills[i] = bill;
    }
    _notify();
  }

  // Payments

  @override
  Stream<List<Claim>> watchClaims({ClaimState? state}) => _watch(() => [
        for (final c in claims)
          if (state == null || c.state == state) c
      ]);

  @override
  Stream<List<Receipt>> watchReceipts({String? billId}) => _watch(() => [
        for (final r in receipts)
          if (billId == null || r.billId == billId) r
      ]);

  @override
  Future<Claim> submitClaim(String billId, ClaimInput input) async {
    if (input.amount <= 0) {
      throw ArgumentError.value(input.amount, 'amount', 'must be positive');
    }
    final trx = input.trxId?.toUpperCase();
    if (input.channel != PayChannel.cash) {
      if (trx == null || trx.isEmpty) {
        throw ArgumentError('TrxID is required for ${input.channel.name}');
      }
      final used = claims.any((c) =>
          c.state != ClaimState.rejected &&
          c.input.channel == input.channel &&
          c.input.trxId?.toUpperCase() == trx);
      if (used) throw DuplicateTrxException(trx);
    }
    final claim = Claim(
        id: _id('claim'), billId: billId, input: input, submittedAt: now());
    claims.add(claim);
    _notify();
    return claim;
  }

  @override
  Future<Receipt> confirmClaim(String claimId) async {
    final i = claims.indexWhere((c) => c.id == claimId);
    final claim = claims[i];
    if (claim.state == ClaimState.confirmed) {
      return receipts.firstWhere((r) => r.claimId == claimId);
    }
    if (claim.state == ClaimState.rejected) {
      throw StateError('A rejected claim cannot be confirmed');
    }
    final b = bills.indexWhere((x) => x.id == claim.billId);
    final bill = bills[b];
    final remaining = bill.owed - claim.input.amount;
    if (remaining < 0) {
      // The extra is held as an advance for the next bill.
      final t = tenancies.firstWhere((t) => t.id == bill.tenancyId);
      _setAdvance(t.id, t.advance - remaining);
      bills[b] = bill.copyWith(paid: bill.total);
    } else {
      bills[b] = bill.copyWith(paid: bill.paid + claim.input.amount);
    }
    claims[i] = claim.copyWith(state: ClaimState.confirmed);
    final receipt = Receipt(
      number: nextReceiptNumber(),
      billId: bill.id,
      claimId: claim.id,
      amount: claim.input.amount,
      paidOn: now(),
      channel: claim.input.channel,
      trxId: claim.input.trxId,
      remaining: remaining,
    );
    receipts.add(receipt);
    _notify();
    return receipt;
  }

  @override
  Future<void> rejectClaim(String claimId, String reason) async {
    final i = claims.indexWhere((c) => c.id == claimId);
    if (claims[i].state != ClaimState.submitted) return;
    claims[i] =
        claims[i].copyWith(state: ClaimState.rejected, rejectReason: reason);
    _notify();
  }

  @override
  Future<Claim> recordCash(
      String billId, Poisha amount, String collectedBy) {
    _staffAction();
    return submitClaim(
        billId,
        ClaimInput(
            channel: PayChannel.cash, amount: amount, paidTo: collectedBy));
  }

  // Issues

  @override
  Stream<List<Issue>> watchIssues({String? unitId}) => _watch(() => [
        for (final i in issues)
          if (unitId == null || i.unitId == unitId) i
      ]);

  @override
  Future<void> report(String unitId, IssueCategory category, String? note,
      String? photoPath) async {
    _staffAction();
    issues.add(Issue(
      id: _id('issue'),
      unitId: unitId,
      category: category,
      note: note,
      photoPath: photoPath,
      reportedAt: now(),
    ));
    _notify();
  }

  @override
  Future<void> advance(String issueId, IssueState state) async {
    final i = issues.indexWhere((x) => x.id == issueId);
    issues[i] = issues[i].copyWith(state: state);
    _notify();
  }
}
