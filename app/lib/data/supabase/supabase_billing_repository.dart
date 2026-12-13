import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../domain/models.dart';
import '../../domain/repositories.dart';

/// What the billing repository needs from the database. A seam so the
/// mapping and the send flow can be tested without a PostgREST server.
/// Rows are plain maps exactly as PostgREST returns them.
abstract interface class BillingSource {
  /// `bill_summaries` rows of the organization.
  Future<List<Map<String, dynamic>>> billSummaries(String orgId);

  /// Charge and adjustment entries with their lines (`journal_lines`), oldest
  /// first. Empty for people who may not read the ledger.
  Future<List<Map<String, dynamic>>> ledgerEntries(String orgId);

  /// Every tenancy, ended ones included, oldest first.
  Future<List<Map<String, dynamic>>> tenancies(String orgId);

  /// Tenancy ids that already have a bill for [period] (`yyyy-mm-dd`).
  Future<Set<String>> billedTenancies(String orgId, String period);

  /// `tenancy_id` and `period` of one bill, or null.
  Future<Map<String, dynamic>?> bill(String orgId, String billId);

  Future<List<Map<String, dynamic>>> runBilling(String orgId, String period);

  /// Asks for the queued SMS to be sent. The counts are the function's own
  /// and cover every organization's queue, so they say only whether anything
  /// failed. Throws when the function cannot be reached or reports an error.
  Future<({int sent, int failed})> deliverSms();

  Future<void> postAdjustment(
    String tenancyId,
    String period,
    String label,
    int amount,
  );
}

class SupabaseBillingSource implements BillingSource {
  SupabaseBillingSource(this._db);
  final sb.SupabaseClient _db;

  @override
  Future<List<Map<String, dynamic>>> billSummaries(String orgId) async =>
      List<Map<String, dynamic>>.from(
        await _db
            .from('bill_summaries')
            .select(
              'bill_id, tenancy_id, period, due_date, sent_at, total, paid',
            )
            .eq('org_id', orgId)
            .order('period', ascending: true)
            .order('bill_id', ascending: true),
      );

  @override
  Future<List<Map<String, dynamic>>> ledgerEntries(String orgId) async =>
      List<Map<String, dynamic>>.from(
        await _db
            .from('journal_entries')
            .select(
              'tenancy_id, period, kind, memo, journal_lines(account, amount)',
            )
            .eq('org_id', orgId)
            .inFilter('kind', ['charge', 'adjustment'])
            .order('posted_at', ascending: true)
            .order('id', ascending: true),
      );

  @override
  Future<List<Map<String, dynamic>>> tenancies(String orgId) async =>
      List<Map<String, dynamic>>.from(
        await _db
            .from('tenancies')
            .select(
              'id, unit_id, tenant_name, phone, rent, service_charge, due_day, '
              'started_on, ended_on',
            )
            .eq('org_id', orgId)
            .order('created_at', ascending: true)
            .order('id', ascending: true),
      );

  @override
  Future<Set<String>> billedTenancies(String orgId, String period) async {
    final rows = await _db
        .from('bills')
        .select('tenancy_id')
        .eq('org_id', orgId)
        .eq('period', period);
    return {for (final r in rows) r['tenancy_id'] as String};
  }

  @override
  Future<Map<String, dynamic>?> bill(String orgId, String billId) => _db
      .from('bills')
      .select('tenancy_id, period')
      .eq('org_id', orgId)
      .eq('id', billId)
      .maybeSingle();

  @override
  Future<List<Map<String, dynamic>>> runBilling(
    String orgId,
    String period,
  ) async => List<Map<String, dynamic>>.from(
    await _db.rpc('run_billing', params: {'p_org': orgId, 'p_period': period}),
  );

  @override
  Future<({int sent, int failed})> deliverSms() async {
    final res = await _db.functions.invoke(
      'deliver-sms',
      method: sb.HttpMethod.post,
    );
    final data = res.data;
    if (data is Map && data['error'] != null) {
      throw StateError('deliver-sms: ${data['error']}');
    }
    if (data is! Map) return (sent: 0, failed: 0);
    return (
      sent: (data['sent'] as num?)?.toInt() ?? 0,
      failed: (data['failed'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<void> postAdjustment(
    String tenancyId,
    String period,
    String label,
    int amount,
  ) async {
    await _db.rpc(
      'post_adjustment',
      params: {
        'p_tenancy': tenancyId,
        'p_period': period,
        'p_label': label,
        'p_amount': amount,
      },
    );
  }
}

/// Monthly bills of one organization, from Supabase. Money comes from the
/// ledger: totals and paid amounts from `bill_summaries`, items from the
/// journal. Row-level security decides who sees what.
class SupabaseBillingRepository implements BillingRepository {
  SupabaseBillingRepository(sb.SupabaseClient client, String orgId)
    : this.withSource(SupabaseBillingSource(client), orgId);

  SupabaseBillingRepository.withSource(this._source, this.orgId);

  final BillingSource _source;
  final String orgId;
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

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static DateTime _parseDate(Object? v) {
    final d = DateTime.parse(v as String);
    return DateTime(d.year, d.month, d.day);
  }

  static const _kinds = {
    'income_rent': BillItemKind.rent,
    'income_service': BillItemKind.serviceCharge,
    'income_adjustment': BillItemKind.adjustment,
  };

  Tenancy _tenancy(Map<String, dynamic> r) => Tenancy(
    id: r['id'] as String,
    unitId: r['unit_id'] as String,
    tenantName: r['tenant_name'] as String,
    phone: r['phone'] as String?,
    rent: (r['rent'] as num).toInt(),
    serviceCharge: (r['service_charge'] as num).toInt(),
    dueDay: (r['due_day'] as num).toInt(),
  );

  /// Items per `tenancy|period`, from the charge and adjustment entries.
  Map<String, List<BillItem>> _items(List<Map<String, dynamic>> entries) {
    final out = <String, List<BillItem>>{};
    for (final e in entries) {
      final period = e['period'] as String?;
      if (period == null) continue;
      final key = '${e['tenancy_id']}|$period';
      for (final l in (e['journal_lines'] as List? ?? const [])) {
        final kind = _kinds[l['account']];
        if (kind == null) continue;
        // Income is credited, so the line is negative.
        out
            .putIfAbsent(key, () => [])
            .add(
              BillItem(
                kind,
                -(l['amount'] as num).toInt(),
                note: kind == BillItemKind.adjustment
                    ? e['memo'] as String?
                    : null,
              ),
            );
      }
    }
    // Rent, service charge, adjustments; ledger order within each kind.
    for (final list in out.values) {
      final ordered = [
        for (final k in BillItemKind.values) ...list.where((i) => i.kind == k),
      ];
      list
        ..clear()
        ..addAll(ordered);
    }
    return out;
  }

  @override
  Stream<List<Bill>> watchBills({DateTime? period, String? tenancyId}) =>
      _watch(() async {
        final summaries = await _source.billSummaries(orgId);
        final items = _items(await _source.ledgerEntries(orgId));
        final bills = <Bill>[];
        for (final r in summaries) {
          final p = _parseDate(r['period']);
          final tid = r['tenancy_id'] as String;
          if (period != null && p != period) continue;
          if (tenancyId != null && tid != tenancyId) continue;
          final total = (r['total'] as num).toInt();
          // A person who may read bills but not the ledger lines still gets
          // the right total, as one item.
          final lines =
              items['$tid|${r['period']}'] ??
              [if (total != 0) BillItem(BillItemKind.rent, total)];
          final sent = r['sent_at'] as String?;
          bills.add(
            Bill(
              id: r['bill_id'] as String,
              tenancyId: tid,
              period: p,
              dueDate: _parseDate(r['due_date']),
              items: lines,
              paid: (r['paid'] as num).toInt(),
              sentAt: sent == null ? null : DateTime.parse(sent).toLocal(),
            ),
          );
        }
        return bills;
      });

  @override
  Future<BillingPreview> preview(DateTime period) async {
    final billed = await _source.billedTenancies(orgId, _date(period));
    final next = DateTime(period.year, period.month + 1);
    final lines = <(Tenancy, Poisha)>[];
    for (final r in await _source.tenancies(orgId)) {
      final t = _tenancy(r);
      if (billed.contains(t.id)) continue;
      final started = _parseDate(r['started_on']);
      final endedRaw = r['ended_on'];
      if (!started.isBefore(next)) continue;
      if (endedRaw != null && _parseDate(endedRaw).isBefore(period)) continue;
      final amount = t.rent + t.serviceCharge;
      if (amount <= 0) continue;
      lines.add((t, amount));
    }
    return BillingPreview(period, lines);
  }

  /// Creates the month's bills, then asks for the messages to go out. The
  /// outbox is what retries, so delivery is asked for on every send, even
  /// when nothing new was queued. A failed delivery never undoes the bills:
  /// it sets [BillingResult.deliveryFailed] and the messages stay queued.
  /// [BillingResult.sent] is read back from this organization's bills of the
  /// month (those with a sent time), not from the function's own count, which
  /// covers every organization and every retry.
  @override
  Future<BillingResult> send(DateTime period) async {
    final p = _date(period);
    final before = await _source.billedTenancies(orgId, p);
    final rows = await _source.runBilling(orgId, p);
    refresh();
    final freshIds = {
      for (final r in rows)
        if (!before.contains(r['tenancy_id'])) r['tenancy_id'] as String,
    };
    var failed = false;
    try {
      final out = await _source.deliverSms();
      failed = out.failed > 0;
    } catch (error) {
      // Log the cause only, never message bodies or links.
      debugPrint('deliver-sms failed: ${error.runtimeType}: $error');
      failed = true;
    }
    var sent = 0;
    try {
      sent = [
        for (final r in await _source.billSummaries(orgId))
          if (r['sent_at'] != null && _parseDate(r['period']) == period) r,
      ].length;
    } catch (error) {
      debugPrint('bill read failed: ${error.runtimeType}: $error');
    }
    refresh();
    final missing = <Tenancy>[];
    if (freshIds.isNotEmpty) {
      for (final r in await _source.tenancies(orgId)) {
        final phone = r['phone'] as String?;
        if (freshIds.contains(r['id']) &&
            (phone == null || phone.trim().isEmpty)) {
          missing.add(_tenancy(r));
        }
      }
    }
    return BillingResult(sent, missing, deliveryFailed: failed);
  }

  @override
  Future<void> addAdjustment(String billId, String label, Poisha amount) async {
    final bill = await _source.bill(orgId, billId);
    if (bill == null) throw StateError('Bill not found: $billId');
    await _source.postAdjustment(
      bill['tenancy_id'] as String,
      bill['period'] as String,
      label,
      amount,
    );
    refresh();
  }
}
