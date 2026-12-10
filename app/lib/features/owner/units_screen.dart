import 'package:flutter/material.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../design/theme.dart';
import '../../design/widgets/unit_grid.dart';
import '../../domain/models.dart';
import '../../domain/status.dart';
import 'unit_sheet.dart';

class UnitsScreen extends StatefulWidget {
  const UnitsScreen({super.key});

  @override
  State<UnitsScreen> createState() => _UnitsScreenState();
}

class _UnitsScreenState extends State<UnitsScreen> {
  bool _payment = true;
  String? _buildingId;

  /// Payment view: the oldest bill that still needs attention, else paid.
  UiStatus _paymentStatus(AppData data, Unit unit) {
    final tenancy = data.tenancyOfUnit(unit.id);
    if (tenancy == null) return occupancyStatus(unit.occupancy);
    final bills = data.billsOf(tenancy.id);
    if (bills.isEmpty) return UiStatus.upcoming;
    for (final wanted in [
      UiStatus.overdue,
      UiStatus.waiting,
      UiStatus.partial,
      UiStatus.due,
    ]) {
      if (bills.any((b) => data.status(b) == wanted)) return wanted;
    }
    return UiStatus.paid;
  }

  @override
  Widget build(BuildContext context) => DataView((context, data) {
        final l = context.l10n;
        if (data.buildings.isEmpty) {
          return RsPage(title: l.tabUnits, children: [Note(l.noUnits)]);
        }
        final building = data.buildings
                .where((b) => b.id == _buildingId)
                .firstOrNull ??
            data.buildings.first;
        final units =
            data.units.where((u) => u.buildingId == building.id).toList();
        final floors = units.map((u) => u.floor).toSet().toList()
          ..sort((a, b) => b.compareTo(a));

        return RsPage(
          title: building.name,
          context_: building.area,
          children: [
            if (data.buildings.length > 1)
              DropdownButtonFormField<String>(
                initialValue: building.id,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.building),
                items: [
                  for (final b in data.buildings)
                    DropdownMenuItem(value: b.id, child: Text(b.name)),
                ],
                onChanged: (v) => setState(() => _buildingId = v),
              ),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: true, label: Text(l.viewPayment)),
                ButtonSegment(value: false, label: Text(l.viewOccupancy)),
              ],
              selected: {_payment},
              onSelectionChanged: (s) => setState(() => _payment = s.first),
            ),
            UnitGrid(
              floors: [
                for (final f in floors)
                  GridFloor(l.floorLabel('$f'), [
                    for (final u in units)
                      if (u.floor == f)
                        (
                          u.code,
                          _payment
                              ? _paymentStatus(data, u)
                              : occupancyStatus(u.occupancy)
                        ),
                  ]),
              ],
              onTapUnit: (code) => showUnitSheet(
                  context, data, units.firstWhere((u) => u.code == code)),
            ),
          ],
        );
      });
}
