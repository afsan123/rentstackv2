import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/data/supabase/supabase_payment_repository.dart';
import 'package:rentstack/domain/models.dart';
import 'package:rentstack/domain/repositories.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class FakeSource implements PaymentSource {
  List<Map<String, dynamic>> claimRows = [];
  List<Map<String, dynamic>> receiptRows = [];
  List<Map<String, dynamic>> owedRows = [];
  Object? submitError;
  final calls = <String>[];
  final idems = <String>[];

  @override
  Future<List<Map<String, dynamic>>> claims(String o) async => claimRows;
  @override
  Future<Map<String, dynamic>?> claim(String o, String id) async =>
      claimRows.where((r) => r['id'] == id).firstOrNull;
  @override
  Future<List<Map<String, dynamic>>> receipts(String o) async => receiptRows;
  @override
  Future<Map<String, dynamic>?> receipt(String o, String id) async =>
      receiptRows.where((r) => r['id'] == id).firstOrNull;
  @override
  Future<List<Map<String, dynamic>>> billOwed(String o) async => owedRows;

  @override
  Future<String> submitMyClaim({
    required String billId,
    required String channel,
    required int amount,
    String? trxId,
    String? paidTo,
  }) async {
    calls.add('submit:$billId:$channel:$amount:$trxId:$paidTo');
    if (submitError != null) throw submitError!;
    claimRows.add(_claim('new-claim', billId, channel, amount, trxId));
    return 'new-claim';
  }

  @override
  Future<String> confirmClaim(String claimId) async {
    calls.add('confirm:$claimId');
    return 'r1';
  }

  @override
  Future<void> rejectClaim(String claimId, String reason) async {
    calls.add('reject:$claimId:$reason');
  }

  @override
  Future<String> recordCash({
    required String billId,
    required int amount,
    required String collectedBy,
    required String idem,
  }) async {
    calls.add('cash:$billId:$amount:$collectedBy');
    idems.add(idem);
    claimRows.add(_claim('cash-claim', billId, 'cash', amount, null));
    return 'cash-claim';
  }
}

Map<String, dynamic> _claim(
  String id,
  String bill,
  String channel,
  int amount,
  String? trx, {
  String state = 'submitted',
  String? reason,
}) => {
  'id': id,
  'bill_id': bill,
  'channel': channel,
  'amount': amount,
  'trx_id': trx,
  'paid_to': null,
  'state': state,
  'reject_reason': reason,
  'submitted_at': '2026-12-09T04:30:00+00:00',
};

Map<String, dynamic> _receipt(String id, String bill) => {
  'id': id,
  'bill_id': bill,
  'claim_id': 'c-$id',
  'number': 'R-000001',
  'amount': 500000,
  'channel': 'bkash',
  'trx_id': 'TRX1',
  'paid_on': '2026-12-09',
};

void main() {
  late FakeSource source;
  late SupabasePaymentRepository repo;
  var keyN = 0;
  setUp(() {
    source = FakeSource();
    keyN = 0;
    repo = SupabasePaymentRepository.withSource(
      source,
      'org',
      newKey: () => 'key-${++keyN}',
    );
  });
  tearDown(() => repo.dispose());

  test('claims map the database rows', () async {
    source.claimRows = [
      _claim('c1', 'b1', 'bkash', 500000, 'TRX1'),
      _claim('c2', 'b2', 'rocket', 100, 'RK1', state: 'rejected', reason: 'No'),
    ];
    final all = await repo.watchClaims().first;
    expect(all.map((c) => c.id), ['c1', 'c2']);
    expect(all[0].input.channel, PayChannel.bkash);
    expect(all[0].input.amount, 500000);
    expect(all[0].input.trxId, 'TRX1');
    expect(all[0].state, ClaimState.submitted);
    expect(all[1].input.channel, PayChannel.rocket);
    expect(all[1].state, ClaimState.rejected);
    expect(all[1].rejectReason, 'No');
  });

  test('claims can be filtered by state', () async {
    source.claimRows = [
      _claim('c1', 'b1', 'bkash', 1, 'T'),
      _claim('c2', 'b1', 'bkash', 1, 'U', state: 'rejected', reason: 'x'),
    ];
    final rejected = await repo.watchClaims(state: ClaimState.rejected).first;
    expect(rejected.map((c) => c.id), ['c2']);
  });

  test('a receipt carries what is still owed on its bill', () async {
    source.receiptRows = [_receipt('r1', 'b1'), _receipt('r2', 'b2')];
    source.owedRows = [
      {'bill_id': 'b1', 'owed': 600000},
      {'bill_id': 'b2', 'owed': -2500},
    ];
    final all = await repo.watchReceipts().first;
    expect(all.map((r) => r.remaining), [600000, -2500]);
    expect(all.first.number, 'R-000001');
    expect(all.first.paidOn, DateTime(2026, 12, 9));
    expect(all.first.channel, PayChannel.bkash);
    final one = await repo.watchReceipts(billId: 'b2').first;
    expect(one.map((r) => r.billId), ['b2']);
  });

  test('submitting sends the claim and returns it', () async {
    final claim = await repo.submitClaim(
      'b1',
      const ClaimInput(
        channel: PayChannel.nagad,
        amount: 400000,
        trxId: 'N1',
      ),
    );
    expect(source.calls.single, 'submit:b1:nagad:400000:N1:null');
    expect(claim.id, 'new-claim');
    expect(claim.input.channel, PayChannel.nagad);
    expect(claim.state, ClaimState.submitted);
  });

  test('a duplicate TrxID becomes DuplicateTrxException', () async {
    source.submitError = const sb.PostgrestException(
      message: 'duplicate_trx',
      code: '23505',
    );
    expect(
      repo.submitClaim(
        'b1',
        const ClaimInput(
          channel: PayChannel.bkash,
          amount: 1,
          trxId: 'DUP1',
        ),
      ),
      throwsA(
        isA<DuplicateTrxException>().having((e) => e.trxId, 'trxId', 'DUP1'),
      ),
    );
  });

  test('the other refusals are named', () async {
    const words = {
      'amount_exceeds_owed': ClaimRefusal.exceedsOwed,
      'nothing_owed': ClaimRefusal.nothingOwed,
      'claim_pending': ClaimRefusal.pending,
      'invalid_claim': ClaimRefusal.invalid,
      'not_found': ClaimRefusal.notFound,
    };
    for (final e in words.entries) {
      source.submitError = sb.PostgrestException(message: e.key, code: 'x');
      await expectLater(
        repo.submitClaim(
          'b1',
          const ClaimInput(channel: PayChannel.bkash, amount: 1, trxId: 'T'),
        ),
        throwsA(
          isA<ClaimRefusedException>().having((x) => x.reason, 'reason', e.value),
        ),
      );
    }
  });

  test('an error it does not know passes through', () async {
    source.submitError = const sb.PostgrestException(message: 'boom');
    expect(
      repo.submitClaim(
        'b1',
        const ClaimInput(channel: PayChannel.bkash, amount: 1, trxId: 'T'),
      ),
      throwsA(isA<sb.PostgrestException>()),
    );
  });

  test('confirming returns the receipt', () async {
    source.receiptRows = [_receipt('r1', 'b1')];
    source.owedRows = [
      {'bill_id': 'b1', 'owed': 0},
    ];
    final receipt = await repo.confirmClaim('c1');
    expect(source.calls.single, 'confirm:c1');
    expect(receipt.number, 'R-000001');
    expect(receipt.remaining, 0);
  });

  test('rejecting passes the reason', () async {
    await repo.rejectClaim('c1', 'No such payment');
    expect(source.calls.single, 'reject:c1:No such payment');
  });

  test('each cash entry gets its own key', () async {
    final claim = await repo.recordCash('b1', 300000, 'Karim');
    await repo.recordCash('b1', 100, 'Karim');
    expect(claim.input.channel, PayChannel.cash);
    expect(source.idems, ['key-1', 'key-2']);
  });

  test('a write refreshes what is being watched', () async {
    final seen = <int>[];
    final sub = repo.watchClaims().listen((l) => seen.add(l.length));
    await Future<void>.delayed(Duration.zero);
    await repo.submitClaim(
      'b1',
      const ClaimInput(channel: PayChannel.bkash, amount: 1, trxId: 'Z'),
    );
    await Future<void>.delayed(Duration.zero);
    expect(seen, [0, 1]);
    await sub.cancel();
  });
}
