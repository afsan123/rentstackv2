import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/clock.dart';
import '../data/demo/demo_seed.dart';
import '../data/providers.dart';
import '../design/theme.dart';
import '../domain/models.dart';
import '../domain/status.dart';
import 'page.dart';

UiStatus occupancyStatus(Occupancy o) => switch (o) {
      Occupancy.occupied => UiStatus.occupied,
      Occupancy.vacant => UiStatus.vacant,
      Occupancy.noticeGiven => UiStatus.noticeGiven,
      Occupancy.underRepair => UiStatus.underRepair,
    };

/// Everything the screens read, joined in one place.
class AppData {
  const AppData({
    required this.buildings,
    required this.units,
    required this.tenancies,
    required this.bills,
    required this.claims,
    required this.receipts,
    required this.issues,
    required this.today,
  });

  final List<Building> buildings;
  final List<Unit> units;
  final List<Tenancy> tenancies;
  final List<Bill> bills;
  final List<Claim> claims;
  final List<Receipt> receipts;
  final List<Issue> issues;
  final DateTime today;

  Unit unit(String id) => units.firstWhere((u) => u.id == id);
  Tenancy tenancy(String id) => tenancies.firstWhere((t) => t.id == id);
  Tenancy? tenancyOfUnit(String unitId) =>
      tenancies.where((t) => t.unitId == unitId).firstOrNull;
  Bill bill(String id) => bills.firstWhere((b) => b.id == id);
  Tenancy tenancyOfBill(Bill b) => tenancy(b.tenancyId);
  Unit unitOfBill(Bill b) => unit(tenancyOfBill(b).unitId);
  Building buildingOf(Unit u) =>
      buildings.firstWhere((b) => b.id == u.buildingId);

  /// The signed-in tenant's tenancy: fixed in demo, or the single tenancy RLS
  /// returns in live mode.
  Tenancy? activeTenancy(AppMode mode) => mode == AppMode.demo
      ? tenancies.where((t) => t.id == demoTenancyId).firstOrNull
      : tenancies.firstOrNull;

  UiStatus status(Bill b) => billStatus(b, claims, today);

  /// For a flat on the building: its oldest bill that still needs attention,
  /// else paid.
  UiStatus paymentStatusOf(Unit unit) {
    final tenancy = tenancyOfUnit(unit.id);
    if (tenancy == null) return occupancyStatus(unit.occupancy);
    final bills = billsOf(tenancy.id);
    if (bills.isEmpty) return UiStatus.upcoming;
    for (final wanted in [
      UiStatus.overdue,
      UiStatus.waiting,
      UiStatus.partial,
      UiStatus.due,
    ]) {
      if (bills.any((b) => status(b) == wanted)) return wanted;
    }
    return UiStatus.paid;
  }

  List<Bill> billsOf(String tenancyId) =>
      [for (final b in bills) if (b.tenancyId == tenancyId) b]
        ..sort((a, b) => b.period.compareTo(a.period));

  DateTime get thisMonth => DateTime(today.year, today.month);

  /// The most recent month that has bills.
  DateTime get latestPeriod => bills.isEmpty
      ? thisMonth
      : bills.map((b) => b.period).reduce((a, b) => a.isAfter(b) ? a : b);

  bool get thisMonthBilled =>
      tenancies.isNotEmpty &&
      tenancies.every((t) =>
          bills.any((b) => b.tenancyId == t.id && b.period == thisMonth));

  /// Overdue first, then by how old the bill is.
  List<Bill> unpaid() {
    int rank(Bill b) => switch (status(b)) {
          UiStatus.overdue => 0,
          UiStatus.partial => 1,
          _ => 2,
        };
    return [
      for (final b in bills)
        if (status(b) != UiStatus.paid && status(b) != UiStatus.waiting) b
    ]..sort((a, b) {
        final byRank = rank(a).compareTo(rank(b));
        if (byRank != 0) return byRank;
        final byPeriod = a.period.compareTo(b.period);
        if (byPeriod != 0) return byPeriod;
        return unitOfBill(a).code.compareTo(unitOfBill(b).code);
      });
  }
}

final appDataProvider = Provider<AsyncValue<AppData>>((ref) {
  final buildings = ref.watch(buildingsProvider);
  final units = ref.watch(unitsProvider);
  final tenancies = ref.watch(tenanciesProvider);
  final bills = ref.watch(billsProvider);
  final claims = ref.watch(claimsProvider);
  final receipts = ref.watch(receiptsProvider);
  final issues = ref.watch(issuesProvider);
  final all = [buildings, units, tenancies, bills, claims, receipts, issues];
  for (final v in all) {
    if (v.hasError) return AsyncError(v.error!, v.stackTrace!);
  }
  if (all.any((v) => !v.hasValue)) return const AsyncLoading();
  return AsyncData(AppData(
    buildings: buildings.requireValue,
    units: units.requireValue,
    tenancies: tenancies.requireValue,
    bills: bills.requireValue,
    claims: claims.requireValue,
    receipts: receipts.requireValue,
    issues: issues.requireValue,
    today: ref.watch(clockProvider)(),
  ));
});

/// Builds a screen from [AppData], with skeleton and error states.
class DataView extends ConsumerWidget {
  const DataView(this.builder, {super.key});

  final Widget Function(BuildContext context, AppData data) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(appDataProvider)) {
      AsyncData(:final value) => builder(context, value),
      AsyncError() => Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(RsSpacing.s5),
              child: Text(context.l10n.loadError, textAlign: TextAlign.center),
            ),
          ),
        ),
      _ => const _Skeleton(),
    };
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => RsPage(
        title: '',
        children: [
          for (var i = 0; i < 4; i++)
            Container(
              height: 72,
              decoration: BoxDecoration(
                color: context.rs.surfaceSunken,
                borderRadius: BorderRadius.circular(RsRadius.md),
              ),
            ),
        ],
      );
}
