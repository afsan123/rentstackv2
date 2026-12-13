import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/data/supabase/supabase_billing_repository.dart';
import 'package:rentstack/domain/models.dart';

class FakeSource implements BillingSource {
  List<Map<String, dynamic>> summaries = [];
  List<Map<String, dynamic>> entries = [];
  List<Map<String, dynamic>> tenants = [];
  final billed = <String>{};
  Map<String, dynamic>? billRow;
  bool deliveryFails = false;

  /// What deliver-sms reports as failed (it counts every organization).
  int reportedFailed = 0;

  /// What it reports as sent: global, so it may be far more than this org's.
  int? reportedSent;

  /// Tenancies whose bill has a sent_at (set when delivery sends it).
  final sentTenancies = <String>{};
  final queuedTenancies = <String>{};
  int deliverCalls = 0;
  final adjustments = <List<Object>>[];

  /// Messages in the outbox, waiting for delivery.
  int pending = 0;

  /// Like run_billing: bills every tenancy not yet billed.
  @override
  Future<List<Map<String, dynamic>>> runBilling(String o, String p) async {
    final rows = <Map<String, dynamic>>[];
    for (final t in tenants) {
      final id = t['id'] as String;
      final isNew = billed.add(id);
      final queued = isNew && t['phone'] != null;
      if (queued) {
        pending++;
        queuedTenancies.add(id);
      }
      rows.add({'tenancy_id': id, 'bill_id': 'bill-$id', 'queued': queued});
    }
    return rows;
  }

  @override
  Future<({int sent, int failed})> deliverSms() async {
    deliverCalls++;
    if (deliveryFails) throw StateError('sms provider not configured');
    final n = pending;
    pending = 0;
    sentTenancies.addAll(queuedTenancies);
    return (sent: reportedSent ?? n, failed: reportedFailed);
  }

  @override
  Future<List<Map<String, dynamic>>> billSummaries(String o) async => [
    ...summaries,
    for (final id in billed)
      {
        'bill_id': 'bill-$id',
        'tenancy_id': id,
        'period': '2026-12-01',
        'due_date': '2027-01-05',
        'sent_at': sentTenancies.contains(id)
            ? '2026-12-09T04:30:00+00:00'
            : null,
        'total': 1000000,
        'paid': 0,
      },
  ];
  @override
  Future<List<Map<String, dynamic>>> ledgerEntries(String o) async => entries;
  @override
  Future<List<Map<String, dynamic>>> tenancies(String o) async => tenants;
  @override
  Future<Set<String>> billedTenancies(String o, String p) async => {...billed};
  @override
  Future<Map<String, dynamic>?> bill(String o, String id) async => billRow;
  @override
  Future<void> postAdjustment(String t, String p, String l, int a) async =>
      adjustments.add([t, p, l, a]);
}

Map<String, dynamic> tenant(
  String id, {
  String? phone,
  int rent = 1000000,
  int service = 0,
  String started = '2026-01-01',
  String? ended,
}) => {
  'id': id,
  'unit_id': 'u-$id',
  'tenant_name': 'T $id',
  'phone': phone,
  'rent': rent,
  'service_charge': service,
  'due_day': 5,
  'started_on': started,
  'ended_on': ended,
};

void main() {
  late FakeSource src;
  late SupabaseBillingRepository repo;
  final period = DateTime(2026, 12);

  setUp(() {
    src = FakeSource();
    repo = SupabaseBillingRepository.withSource(src, 'org');
  });
  tearDown(() => repo.dispose());

  test(
    'bill_summaries rows map to bills with items, paid and sentAt',
    () async {
      src.summaries = [
        {
          'bill_id': 'b1',
          'tenancy_id': 't1',
          'period': '2026-12-01',
          'due_date': '2027-01-05',
          'sent_at': '2026-12-09T04:30:00+00:00',
          'total': 1250000,
          'paid': 500000,
        },
      ];
      src.entries = [
        {
          'tenancy_id': 't1',
          'period': '2026-12-01',
          'kind': 'charge',
          'memo': null,
          'journal_lines': [
            {'account': 'receivable', 'amount': 1200000},
            {'account': 'income_rent', 'amount': -1000000},
            {'account': 'income_service', 'amount': -200000},
          ],
        },
        {
          'tenancy_id': 't1',
          'period': '2026-12-01',
          'kind': 'adjustment',
          'memo': 'Late fee',
          'journal_lines': [
            {'account': 'receivable', 'amount': 50000},
            {'account': 'income_adjustment', 'amount': -50000},
          ],
        },
      ];
      final bills = await repo.watchBills().first;
      final b = bills.single;
      expect(b.period, period);
      expect(b.dueDate, DateTime(2027, 1, 5));
      expect(b.paid, 500000);
      expect(b.sentAt, DateTime.utc(2026, 12, 9, 4, 30).toLocal());
      expect(b.items.map((i) => i.kind), [
        BillItemKind.rent,
        BillItemKind.serviceCharge,
        BillItemKind.adjustment,
      ]);
      expect(b.items.last.note, 'Late fee');
      expect(b.total, 1250000);
      expect(b.owed, 750000);
    },
  );

  test(
    'without readable ledger lines a bill has one item of its total',
    () async {
      src.summaries = [
        {
          'bill_id': 'b1',
          'tenancy_id': 't1',
          'period': '2026-12-01',
          'due_date': '2027-01-05',
          'sent_at': null,
          'total': 900000,
          'paid': 0,
        },
      ];
      final b = (await repo.watchBills().first).single;
      expect(b.total, 900000);
      expect(b.items, hasLength(1));
      expect(b.sentAt, isNull);
    },
  );

  test('watchBills filters by period and tenancy', () async {
    Map<String, dynamic> row(String id, String t, String p) => {
      'bill_id': id,
      'tenancy_id': t,
      'period': p,
      'due_date': '2027-01-05',
      'sent_at': null,
      'total': 100,
      'paid': 0,
    };
    src.summaries = [
      row('a', 't1', '2026-11-01'),
      row('b', 't1', '2026-12-01'),
      row('c', 't2', '2026-12-01'),
    ];
    expect((await repo.watchBills(period: period).first).map((b) => b.id), [
      'b',
      'c',
    ]);
    expect(
      (await repo.watchBills(period: period, tenancyId: 't2').first).map(
        (b) => b.id,
      ),
      ['c'],
    );
  });

  test('send reports sent and lists new tenancies without a phone', () async {
    src.tenants = [tenant('t1', phone: '+8801712345678'), tenant('t2')];
    final r = await repo.send(period);
    expect(r.sent, 1);
    expect(r.missingPhone.map((t) => t.id), ['t2']);
  });

  test('a repeat send with nothing pending reports nothing', () async {
    src.tenants = [tenant('t1', phone: '+8801712345678'), tenant('t2')];
    await repo.send(period);
    final again = await repo.send(period);
    expect(again.sent, 1, reason: 'this month still has one sent bill');
    expect(again.missingPhone, isEmpty);
    expect(again.deliveryFailed, isFalse);
  });

  test(
    'sent counts this organization\'s sent bills, not the function\'s total',
    () async {
      src.tenants = [tenant('t1', phone: '+8801712345678'), tenant('t2')];
      src.reportedSent = 40; // other organizations and retries are in there
      final r = await repo.send(period);
      expect(r.sent, 1);
    },
  );

  test('a delivery that reports failures is flagged', () async {
    src.tenants = [tenant('t1', phone: '+8801712345678')];
    src.reportedFailed = 2;
    final r = await repo.send(period);
    expect(r.deliveryFailed, isTrue);
  });

  test('missingPhone lists only tenancies with no phone number', () async {
    src.tenants = [
      tenant('t1', phone: '+8801712345678'),
      tenant('t2', phone: ''),
      tenant('t3', phone: '  '),
      tenant('t4'),
    ];
    final r = await repo.send(period);
    expect(r.missingPhone.map((t) => t.id), ['t2', 't3', 't4']);
  });

  test(
    'a tenancy with a phone is not listed missing even if unqueued',
    () async {
      src.tenants = [tenant('t1', phone: '+8801712345678')];
      src.billed.add('t1'); // billed earlier: nothing new, so nothing listed
      final r = await repo.send(period);
      expect(r.missingPhone, isEmpty);
    },
  );

  test('a failed delivery does not fail the billing', () async {
    src.tenants = [tenant('t1', phone: '+8801712345678'), tenant('t2')];
    src.deliveryFails = true;
    final r = await repo.send(period);
    expect(r.sent, 0, reason: 'nothing was delivered');
    expect(r.deliveryFailed, isTrue);
    expect(r.missingPhone.map((t) => t.id), ['t2']);
    expect(src.billed, {'t1', 't2'});
  });

  test('a repeat send after a failure delivers the pending messages', () async {
    src.tenants = [tenant('t1', phone: '+8801712345678'), tenant('t2')];
    src.deliveryFails = true;
    await repo.send(period);
    src.deliveryFails = false;
    final again = await repo.send(period);
    expect(again.sent, 1);
    expect(again.deliveryFailed, isFalse);
    expect(again.missingPhone, isEmpty, reason: 'only newly billed are listed');
    expect(src.pending, 0);
    expect(src.deliverCalls, 2);
  });

  test('items are ordered rent, service charge, adjustment', () async {
    src.summaries = [
      {
        'bill_id': 'b1',
        'tenancy_id': 't1',
        'period': '2026-12-01',
        'due_date': '2027-01-05',
        'sent_at': null,
        'total': 1250000,
        'paid': 0,
      },
    ];
    src.entries = [
      {
        'tenancy_id': 't1',
        'period': '2026-12-01',
        'kind': 'adjustment',
        'memo': 'Late fee',
        'journal_lines': [
          {'account': 'income_adjustment', 'amount': -50000},
        ],
      },
      {
        'tenancy_id': 't1',
        'period': '2026-12-01',
        'kind': 'charge',
        'memo': null,
        'journal_lines': [
          {'account': 'income_service', 'amount': -200000},
          {'account': 'income_rent', 'amount': -1000000},
        ],
      },
    ];
    final b = (await repo.watchBills().first).single;
    expect(b.items.map((i) => i.kind), [
      BillItemKind.rent,
      BillItemKind.serviceCharge,
      BillItemKind.adjustment,
    ]);
  });

  test('preview skips billed, ended, not started and zero tenancies', () async {
    src.tenants = [
      tenant('ok', rent: 1000000, service: 200000),
      tenant('billed'),
      tenant('ended', ended: '2026-11-30'),
      tenant('endsInPeriod', ended: '2026-12-01'),
      tenant('future', started: '2027-01-01'),
      tenant('zero', rent: 0),
    ];
    src.billed.add('billed');
    final p = await repo.preview(period);
    expect(p.lines.map((l) => l.$1.id), ['ok', 'endsInPeriod']);
    expect(p.lines.first.$2, 1200000);
    expect(src.billed, {'billed'}, reason: 'preview writes nothing');
  });

  test('addAdjustment posts for the bill tenancy and period', () async {
    src.billRow = {'tenancy_id': 't1', 'period': '2026-12-01'};
    await repo.addAdjustment('b1', 'Late fee', 50000);
    expect(src.adjustments.single, ['t1', '2026-12-01', 'Late fee', 50000]);
  });

  test('addAdjustment for an unknown bill throws', () async {
    await expectLater(repo.addAdjustment('x', 'y', 1), throwsStateError);
  });
}
