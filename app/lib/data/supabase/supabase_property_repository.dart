import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../domain/models.dart';
import '../../domain/repositories.dart';

/// Buildings, units and tenancies of one organization, from Supabase.
/// Row-level security decides what each person actually gets back: a
/// caretaker is not given tenant names or phone numbers, for example.
class SupabasePropertyRepository implements PropertyRepository {
  SupabasePropertyRepository(this._db, this.orgId, this._today);

  final sb.SupabaseClient _db;
  final String orgId;
  final DateTime Function() _today;
  final _changed = StreamController<void>.broadcast();

  void dispose() => _changed.close();

  /// Re-reads everything that is being watched.
  void refresh() {
    if (!_changed.isClosed) _changed.add(null);
  }

  /// Emits the current value, then again after every change made here or a
  /// [refresh].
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

  static const _occupancy = {
    'occupied': Occupancy.occupied,
    'vacant': Occupancy.vacant,
    'notice_given': Occupancy.noticeGiven,
    'under_repair': Occupancy.underRepair,
  };

  static String _occupancyName(Occupancy o) => switch (o) {
    Occupancy.occupied => 'occupied',
    Occupancy.vacant => 'vacant',
    Occupancy.noticeGiven => 'notice_given',
    Occupancy.underRepair => 'under_repair',
  };

  Tenancy _tenancy(Map<String, dynamic> r, Poisha advance) => Tenancy(
    id: r['id'] as String,
    unitId: r['unit_id'] as String,
    tenantName: r['tenant_name'] as String,
    phone: r['phone'] as String?,
    rent: (r['rent'] as num).toInt(),
    serviceCharge: (r['service_charge'] as num).toInt(),
    dueDay: (r['due_day'] as num).toInt(),
    advance: advance,
  );

  static const _tenancyColumns =
      'id, unit_id, tenant_name, phone, rent, service_charge, due_day';

  Future<List<Tenancy>> _tenancies({String? unitId}) async {
    var q = _db
        .from('tenancies')
        .select(_tenancyColumns)
        .eq('org_id', orgId)
        .isFilter('ended_on', null);
    if (unitId != null) q = q.eq('unit_id', unitId);
    final rows = await q.order('created_at', ascending: true);
    // Money held for each tenant comes from the ledger. People who may not
    // read the ledger get no rows, so their tenancies show no advance.
    final balances = await _db
        .from('tenancy_balances')
        .select('tenancy_id, advance')
        .eq('org_id', orgId);
    final advance = {
      for (final b in balances)
        b['tenancy_id'] as String: (b['advance'] as num).toInt(),
    };
    return [for (final r in rows) _tenancy(r, advance[r['id']] ?? 0)];
  }

  @override
  Stream<List<Building>> watchBuildings() => _watch(() async {
    final rows = await _db
        .from('properties')
        .select('id, name, area')
        .eq('org_id', orgId)
        .order('created_at', ascending: true);
    return [
      for (final r in rows)
        Building(
          id: r['id'] as String,
          name: r['name'] as String,
          area: r['area'] as String,
        ),
    ];
  });

  @override
  Stream<List<Unit>> watchUnits({String? buildingId}) => _watch(() async {
    var q = _db
        .from('units')
        .select('id, property_id, code, floor, default_rent, occupancy')
        .eq('org_id', orgId);
    if (buildingId != null) q = q.eq('property_id', buildingId);
    final rows = await q
        .order('floor', ascending: true)
        .order('code', ascending: true);
    return [
      for (final r in rows)
        Unit(
          id: r['id'] as String,
          buildingId: r['property_id'] as String,
          code: r['code'] as String,
          floor: (r['floor'] as num).toInt(),
          rent: (r['default_rent'] as num).toInt(),
          occupancy: _occupancy[r['occupancy']] ?? Occupancy.vacant,
        ),
    ];
  });

  @override
  Stream<List<Tenancy>> watchTenancies() => _watch(_tenancies);

  @override
  Stream<Tenancy?> watchTenancy(String unitId) =>
      _watch(() async => (await _tenancies(unitId: unitId)).firstOrNull);

  @override
  Future<String> createBuilding(
    String name,
    String area,
    int floors,
    int unitsPerFloor,
    Poisha defaultRent, {
    Map<String, Poisha> rents = const {},
  }) async {
    final units = [
      for (var floor = 1; floor <= floors; floor++)
        for (var i = 0; i < unitsPerFloor; i++)
          {
            'code': '$floor${String.fromCharCode(65 + i)}',
            'floor': floor,
            'rent':
                rents['$floor${String.fromCharCode(65 + i)}'] ?? defaultRent,
          },
    ];
    final id = await _db.rpc(
      'create_property',
      params: {
        'p_org': orgId,
        'p_name': name,
        'p_area': area,
        'p_units': units,
      },
    );
    refresh();
    return id as String;
  }

  @override
  Future<void> updateUnitRent(String unitId, Poisha rent) async {
    await _db
        .from('units')
        .update({'default_rent': rent})
        .eq('id', unitId)
        .eq('org_id', orgId);
    refresh();
  }

  @override
  Future<void> saveTenancy(Tenancy tenancy) async {
    final fields = {
      'tenant_name': tenancy.tenantName,
      'phone': tenancy.phone,
      'rent': tenancy.rent,
      'service_charge': tenancy.serviceCharge,
      'due_day': tenancy.dueDay,
    };
    final current = (await _tenancies(unitId: tenancy.unitId)).firstOrNull;
    if (current != null) {
      await _db
          .from('tenancies')
          .update(fields)
          .eq('id', current.id)
          .eq('org_id', orgId);
    } else {
      final today = _today();
      await _db.from('tenancies').insert({
        ...fields,
        'org_id': orgId,
        'unit_id': tenancy.unitId,
        'started_on':
            '${today.year.toString().padLeft(4, '0')}-'
            '${today.month.toString().padLeft(2, '0')}-'
            '${today.day.toString().padLeft(2, '0')}',
      });
    }
    await _db
        .from('units')
        .update({'occupancy': _occupancyName(Occupancy.occupied)})
        .eq('id', tenancy.unitId)
        .eq('org_id', orgId);
    refresh();
  }
}
