import 'package:flutter/material.dart';

import '../../app/app_data.dart';
import '../../design/widgets/unit_grid.dart';
import '../../domain/models.dart';
import '../billing/billing_text.dart';
import 'unit_sheet.dart';

/// One building drawn floor by floor; tapping a flat opens its sheet.
class BuildingView extends StatelessWidget {
  const BuildingView(
      {super.key,
      required this.data,
      required this.building,
      this.payment = true});

  final AppData data;
  final Building building;

  /// Colour flats by rent status, or else by who lives there.
  final bool payment;

  @override
  Widget build(BuildContext context) {
    final units =
        data.units.where((u) => u.buildingId == building.id).toList();
    final floors = units.map((u) => u.floor).toSet().toList()
      ..sort((a, b) => b.compareTo(a));
    return UnitGrid(
      floors: [
        for (final f in floors)
          GridFloor(localDigits(context, '$f'), [
            for (final u in units)
              if (u.floor == f)
                (
                  u.code,
                  payment
                      ? data.paymentStatusOf(u)
                      : occupancyStatus(u.occupancy)
                ),
          ]),
      ],
      onTapUnit: (code) => showUnitSheet(
          context, data, units.firstWhere((u) => u.code == code)),
    );
  }
}
