import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/status.dart';
import '../theme.dart';
import 'status_chip.dart';

class GridFloor {
  const GridFloor(this.label, this.units);
  final String label;
  final List<(String code, UiStatus status)> units;
}

/// Floors as rows, top floor first, as the building stands.
class UnitGrid extends StatelessWidget {
  const UnitGrid({super.key, required this.floors, required this.onTapUnit});

  final List<GridFloor> floors;
  final ValueChanged<String> onTapUnit;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Column(
      children: [
        for (final floor in floors)
          Padding(
            padding: const EdgeInsets.only(bottom: RsSpacing.s2),
            child: Row(
              children: [
                SizedBox(
                  width: 56,
                  child: Text(floor.label,
                      style: context.text.labelMedium!
                          .copyWith(color: context.rs.inkMuted)),
                ),
                const SizedBox(width: RsSpacing.s3),
                Expanded(
                  child: LayoutBuilder(builder: (context, box) {
                    const gap = RsSpacing.s2;
                    final perRow = max(
                        1, ((box.maxWidth + gap) / (88 * scale + gap)).floor());
                    final width = (box.maxWidth - gap * (perRow - 1)) / perRow;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final (code, status) in floor.units)
                          SizedBox(
                            width: width,
                            child: _Tile(
                                code: code,
                                status: status,
                                onTap: () => onTapUnit(code)),
                          ),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.code, required this.status, required this.onTap});

  final String code;
  final UiStatus status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = statusStyle(context, status);
    final vacant = status == UiStatus.vacant;
    final radius = BorderRadius.circular(RsRadius.sm);
    final content = Padding(
      padding: const EdgeInsets.all(RsSpacing.s2),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(code, style: context.text.titleMedium),
            Row(
              children: [
                Icon(s.icon, size: 14, color: s.fg),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(s.label,
                      style: context.text.labelMedium!.copyWith(color: s.fg)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    return Semantics(
      label: '$code, ${s.label}',
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: vacant ? context.rs.surface : s.bg,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          // Vacant units read as empty space: dashed outline, no fill.
          child: vacant
              ? CustomPaint(
                  painter: _Dashed(context.rs.lineStrong), child: content)
              : content,
        ),
      ),
    );
  }
}

class _Dashed extends CustomPainter {
  const _Dashed(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Offset.zero & size, const Radius.circular(RsRadius.sm)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 8) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Dashed old) => old.color != color;
}
