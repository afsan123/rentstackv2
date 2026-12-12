import 'package:flutter/material.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../design/theme.dart';
import 'building_view.dart';

class UnitsScreen extends StatefulWidget {
  const UnitsScreen({super.key});

  @override
  State<UnitsScreen> createState() => _UnitsScreenState();
}

class _UnitsScreenState extends State<UnitsScreen> {
  bool _payment = true;
  String? _buildingId;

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
            BuildingView(data: data, building: building, payment: _payment),
          ],
        );
      });
}
