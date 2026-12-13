import 'dart:async';
import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../domain/models.dart';
import '../../domain/repositories.dart';

/// What the payment repository needs from the database. A seam so the mapping
/// and the error handling can be tested without a PostgREST server. Rows are
/// plain maps exactly as PostgREST returns them. Writes throw
/// [sb.PostgrestException]; its message is the database's error word
/// (`duplicate_trx`, `claim_pending`, ...).
abstract interface class PaymentSource {
  /// `payment_claims` rows of the organization, oldest first.
  Future<List<Map<String, dynamic>>> claims(String orgId);

  /// One claim row, or null.
  Future<Map<String, dynamic>?> claim(String orgId, String claimId);

  /// `receipts` rows that are not void, oldest first.
  Future<List<Map<String, dynamic>>> receipts(String orgId);

  /// One receipt row, or null.
  Future<Map<String, dynamic>?> receipt(String orgId, String receiptId);

  /// `bill_id` and `owed` of every bill the caller may read.
  Future<List<Map<String, dynamic>>> billOwed(String orgId);

  /// Returns the new claim's id.
  Future<String> submitMyClaim({
    required String billId,
    required String channel,
    required int amount,
    String? trxId,
    String? paidTo,
  });

  /// Returns the receipt's id.
  Future<String> confirmClaim(String claimId);
  Future<void> rejectClaim(String claimId, String reason);

  /// Returns the claim's id. The same [idem] key returns the same claim.
  Future<String> recordCash({
    required String billId,
    required int amount,
    required String collectedBy,
    required String idem,
  });
}

class SupabasePaymentSource implements PaymentSource {
  SupabasePaymentSource(this._db);
  final sb.SupabaseClient _db;

  static const _claimColumns =
      'id, bill_id, channel, amount, trx_id, paid_to, state, reject_reason, '
      'submitted_at';
  static const _receiptColumns =
      'id, bill_id, claim_id, number, amount, channel, trx_id, paid_on';

  @override
  Future<List<Map<String, dynamic>>> claims(String orgId) async =>
      List<Map<String, dynamic>>.from(
        await _db
            .from('payment_claims')
            .select(_claimColumns)
            .eq('org_id', orgId)
            .order('submitted_at', ascending: true)
            .order('id', ascending: true),
      );

  @override
  Future<Map<String, dynamic>?> claim(String orgId, String claimId) => _db
      .from('payment_claims')
      .select(_claimColumns)
      .eq('org_id', orgId)
      .eq('id', claimId)
      .maybeSingle();

  @override
  Future<List<Map<String, dynamic>>> receipts(String orgId) async =>
      List<Map<String, dynamic>>.from(
        await _db
            .from('receipts')
            .select(_receiptColumns)
            .eq('org_id', orgId)
            .isFilter('voided_at', null)
            .order('seq', ascending: true),
      );

  @override
  Future<Map<String, dynamic>?> receipt(String orgId, String receiptId) => _db
      .from('receipts')
      .select(_receiptColumns)
      .eq('org_id', orgId)
      .eq('id', receiptId)
      .maybeSingle();

  @override
  Future<List<Map<String, dynamic>>> billOwed(String orgId) async =>
      List<Map<String, dynamic>>.from(
        await _db
            .from('bill_summaries')
            .select('bill_id, owed')
            .eq('org_id', orgId)
            .order('bill_id', ascending: true),
      );

  @override
  Future<String> submitMyClaim({
    required String billId,
    required String channel,
    required int amount,
    String? trxId,
    String? paidTo,
  }) async =>
      await _db.rpc(
            'submit_my_claim',
            params: {
              'p_bill': billId,
              'p_channel': channel,
              'p_amount': amount,
              'p_trx_id': trxId,
              'p_paid_to': paidTo,
            },
          )
          as String;

  @override
  Future<String> confirmClaim(String claimId) async =>
      await _db.rpc('confirm_claim', params: {'p_claim': claimId}) as String;

  @override
  Future<void> rejectClaim(String claimId, String reason) async {
    await _db.rpc(
      'reject_claim',
      params: {'p_claim': claimId, 'p_reason': reason},
    );
  }

  @override
  Future<String> recordCash({
    required String billId,
    required int amount,
    required String collectedBy,
    required String idem,
  }) async =>
      await _db.rpc(
            'record_cash',
            params: {
              'p_bill': billId,
              'p_amount': amount,
              'p_collected_by': collectedBy,
              'p_idem': idem,
            },
          )
          as String;
}

/// Claims and receipts of one organization, from Supabase. A claim is not
/// money: it reaches the books only when the owner confirms
/// ([confirmClaim]), which also issues the receipt. Row-level security decides
/// who sees what: owners and managers see all, a tenant sees their own.
class SupabasePaymentRepository implements PaymentRepository {
  SupabasePaymentRepository(sb.SupabaseClient client, String orgId)
    : this.withSource(SupabasePaymentSource(client), orgId);

  SupabasePaymentRepository.withSource(
    this._source,
    this.orgId, {
    String Function()? newKey,
  }) : _newKey = newKey ?? _randomUuid;

  final PaymentSource _source;
  final String orgId;
  final String Function() _newKey;
  final _changed = StreamController<void>.broadcast();

  void dispose() => _changed.close();

  /// Re-reads everything that is being watched.
  void refresh() {
    if (!_changed.isClosed) _changed.add(null);
  }

  Stream<T> _watch<T>(Future<T> Function() load) {
    late StreamController<T> out;
    StreamSubscription<void>? sub;
    Future<void> push() async {
      try {
        final value = await load();
        if (!out.isClosed) out.add(value);
      } catch (error, stack) {
        if (!out.isClosed) out.addError(error, stack);
      }
    }

    out = StreamController<T>(
      onListen: () {
        sub = _changed.stream.listen((_) => push());
        push();
      },
      onCancel: () => sub?.cancel(),
    );
    return out.stream;
  }

  /// A random version 4 UUID, the key that makes a retried cash entry safe.
  static String _randomUuid() {
    final r = Random.secure();
    final b = List<int>.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    String hex(int from, int to) => [
      for (var i = from; i < to; i++) b[i].toRadixString(16).padLeft(2, '0'),
    ].join();
    return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
  }

  static DateTime _parseDate(Object? v) {
    final d = DateTime.parse(v as String);
    return DateTime(d.year, d.month, d.day);
  }

  static const _states = {
    'submitted': ClaimState.submitted,
    'confirmed': ClaimState.confirmed,
    'rejected': ClaimState.rejected,
  };

  static PayChannel _channel(Object? v) =>
      PayChannel.values.byName(v as String);

  Claim _claim(Map<String, dynamic> r) => Claim(
    id: r['id'] as String,
    billId: r['bill_id'] as String,
    input: ClaimInput(
      channel: _channel(r['channel']),
      amount: (r['amount'] as num).toInt(),
      trxId: r['trx_id'] as String?,
      paidTo: r['paid_to'] as String?,
    ),
    submittedAt: DateTime.parse(r['submitted_at'] as String).toLocal(),
    state: _states[r['state']] ?? ClaimState.submitted,
    rejectReason: r['reject_reason'] as String?,
  );

  /// What is still owed on the bill now; the receipt page shows the same
  /// number. Negative reads as an advance.
  Receipt _receipt(Map<String, dynamic> r, Map<String, int> owed) => Receipt(
    number: r['number'] as String,
    billId: r['bill_id'] as String,
    claimId: r['claim_id'] as String,
    amount: (r['amount'] as num).toInt(),
    paidOn: _parseDate(r['paid_on']),
    channel: _channel(r['channel']),
    trxId: r['trx_id'] as String?,
    remaining: owed[r['bill_id']] ?? 0,
  );

  Future<Map<String, int>> _owed() async => {
    for (final r in await _source.billOwed(orgId))
      r['bill_id'] as String: (r['owed'] as num).toInt(),
  };

  @override
  Stream<List<Claim>> watchClaims({ClaimState? state}) => _watch(() async => [
    for (final r in await _source.claims(orgId))
      if (state == null || _states[r['state']] == state) _claim(r),
  ]);

  @override
  Stream<List<Receipt>> watchReceipts({String? billId}) => _watch(() async {
    final owed = await _owed();
    return [
      for (final r in await _source.receipts(orgId))
        if (billId == null || r['bill_id'] == billId) _receipt(r, owed),
    ];
  });

  static const _refusals = {
    'claim_pending': ClaimRefusal.pending,
    'nothing_owed': ClaimRefusal.nothingOwed,
    'amount_exceeds_owed': ClaimRefusal.exceedsOwed,
    'invalid_claim': ClaimRefusal.invalid,
    'not_found': ClaimRefusal.notFound,
  };

  /// Maps the database's error words to the app's exceptions.
  Never _rethrow(sb.PostgrestException e, String? trxId) {
    if (e.message.contains('duplicate_trx')) {
      throw DuplicateTrxException(trxId ?? '');
    }
    for (final entry in _refusals.entries) {
      if (e.message.contains(entry.key)) {
        throw ClaimRefusedException(entry.value);
      }
    }
    throw e;
  }

  Future<Claim> _loadClaim(String id) async {
    final row = await _source.claim(orgId, id);
    if (row == null) throw StateError('Claim not found: $id');
    return _claim(row);
  }

  @override
  Future<Claim> submitClaim(String billId, ClaimInput input) async {
    final String id;
    try {
      id = await _source.submitMyClaim(
        billId: billId,
        channel: input.channel.name,
        amount: input.amount,
        trxId: input.trxId,
        paidTo: input.paidTo,
      );
    } on sb.PostgrestException catch (e) {
      _rethrow(e, input.trxId);
    }
    refresh();
    return _loadClaim(id);
  }

  @override
  Future<Receipt> confirmClaim(String claimId) async {
    final receiptId = await _source.confirmClaim(claimId);
    refresh();
    final row = await _source.receipt(orgId, receiptId);
    if (row == null) throw StateError('Receipt not found: $receiptId');
    return _receipt(row, await _owed());
  }

  @override
  Future<void> rejectClaim(String claimId, String reason) async {
    await _source.rejectClaim(claimId, reason);
    refresh();
  }

  @override
  Future<Claim> recordCash(
    String billId,
    Poisha amount,
    String collectedBy,
  ) async {
    final id = await _source.recordCash(
      billId: billId,
      amount: amount,
      collectedBy: collectedBy,
      idem: _newKey(),
    );
    refresh();
    return _loadClaim(id);
  }
}
