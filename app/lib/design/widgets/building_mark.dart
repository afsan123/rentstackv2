import 'package:flutter/material.dart';

import '../theme.dart';

/// A tiny building, three floors, mostly paid: the app in one picture.
class BuildingMark extends StatelessWidget {
  const BuildingMark({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.rs;
    Widget flat(Color color) => Container(
          width: 14,
          height: 11,
          margin: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(3)),
        );
    return ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final floor in [
            [c.evergreen, c.lineStrong],
            [c.evergreen, c.evergreen],
            [c.evergreen, c.evergreen],
          ])
            Row(
                mainAxisSize: MainAxisSize.min,
                children: [for (final color in floor) flat(color)]),
          Container(width: 34, height: 3, color: c.ink),
        ],
      ),
    );
  }
}
