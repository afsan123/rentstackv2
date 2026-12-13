import 'dart:async';

import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../domain/models.dart';
import '../../domain/repositories.dart';

/// Claims and receipts for one organization, backed by Supabase.
class SupabasePaymentRepository implements PaymentRepository {
  SupabasePaymentRepository(
    this._db,
    this.orgId, {
    this.onLedgerChanged,
  });

  final sb.SupabaseClient _db;
  final String orgId;
  final VoidCallback? onLedgerChanged;
  final _changed = StreamController<void>.broadcast();

  void dispose() => _changed.close();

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

  static PayChannel _channel(String name) => PayChannel.values.firstWhere(
        (c) => c.name == name,
        orElse: () => PayChannel.bkash,
      );

  static ClaimState _claimState(String name) => ClaimState.values.firstWhere(
        (s) => s.name == name,
        orElse: () => ClaimState.submitted,
      );

  static Claim _mapClaim(Map<String, dynamic> r) => Claim(
        id: r['id'] as String,
        billId: r['bill_id'] as String,
        input: ClaimInput(
          channel: _channel(r['channel'] as String),
          amount: (r['amount'] as num).toInt(),
          trxId: r['trx_id'] as String?,
          paidTo: r['paid_to'] as String?,
        ),
        submittedAt: DateTime.parse(r['submitted_at'] as String).toLocal(),
        state: _claimState(r['state'] as String),
        rejectReason: r['reject_reason'] as String?,
      );

  static Receipt _mapReceipt(Map<String, dynamic> r) => Receipt(
        number: r['number'] as String,
        billId: r['bill_id'] as String,
        claimId: r['claim_id'] as String,
        amount: (r['amount'] as num).toInt(),
        paidOn: DateTime.parse(r['paid_on'] as String).toLocal(),
        channel: _channel(r['channel'] as String),
        trxId: r['trx_id'] as String?,
        remaining: (r['remaining'] as num).toInt(),
      );

  @override
  Stream<List<Claim>> watchClaims({ClaimState? state}) => _watch(() async {
        var q = _db
            .from('payment_claims')
            .select(
              'id, bill_id, channel, amount, trx_id, paid_to, submitted_at, '
              'state, reject_reason',
            )
            .eq('org_id', orgId);
        if (state != null) q = q.eq('state', state.name);
        final rows = await q.order('submitted_at', ascending: true);
        return [for (final r in rows) _mapClaim(r)];
      });

  @override
  Stream<List<Receipt>> watchReceipts({String? billId}) => _watch(() async {
        var q = _db
            .from('receipts')
            .select(
              'number, bill_id, claim_id, amount, paid_on, channel, trx_id, '
              'remaining',
            )
            .eq('org_id', orgId);
        if (billId != null) q = q.eq('bill_id', billId);
        final rows = await q.order('paid_on', ascending: false);
        return [for (final r in rows) _mapReceipt(r)];
      });

  @override
  Future<Claim> submitClaim(String billId, ClaimInput input) async {
    try {
      final row = await _db.rpc(
        'submit_claim',
        params: {
          'p_bill': billId,
          'p_channel': input.channel.name,
          'p_amount': input.amount,
          'p_trx_id': input.trxId,
          'p_paid_to': input.paidTo,
        },
      );
      refresh();
      return _mapClaim(Map<String, dynamic>.from(row as Map));
    } on sb.PostgrestException catch (e) {
      if (e.code == '23505' || e.message.contains('duplicate_trx')) {
        throw DuplicateTrxException(input.trxId ?? '');
      }
      rethrow;
    }
  }

  @override
  Future<Receipt> confirmClaim(String claimId) async {
    final row = await _db.rpc(
      'confirm_claim',
      params: {'p_claim': claimId},
    );
    refresh();
    onLedgerChanged?.call();
    return _mapReceipt(Map<String, dynamic>.from(row as Map));
  }

  @override
  Future<void> rejectClaim(String claimId, String reason) async {
    await _db.rpc(
      'reject_claim',
      params: {'p_claim': claimId, 'p_reason': reason},
    );
    refresh();
  }

  @override
  Future<Claim> recordCash(
    String billId,
    Poisha amount,
    String collectedBy,
  ) async {
    final row = await _db.rpc(
      'record_cash',
      params: {
        'p_bill': billId,
        'p_amount': amount,
        'p_collected_by': collectedBy,
      },
    );
    refresh();
    return _mapClaim(Map<String, dynamic>.from(row as Map));
  }
}
