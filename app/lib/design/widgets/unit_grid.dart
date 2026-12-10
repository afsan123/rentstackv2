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

/// The word on a tile. Shorter than the chip's, so a floor fits one row.
String _tileWord(BuildContext context, UiStatus status) {
  final l = context.l10n;
  return switch (status) {
    UiStatus.due => l.tileDue,
    UiStatus.partial => l.tilePartial,
    UiStatus.waiting => l.tileWaiting,
    UiStatus.occupied => l.tileOccupied,
    UiStatus.noticeGiven => l.tileLeaving,
    UiStatus.underRepair => l.tileRepair,
    _ => statusStyle(context, status).label,
  };
}

/// The building as it stands: top floor first, one row per floor,
/// sitting on a ground line.
class UnitGrid extends StatelessWidget {
  const UnitGrid({super.key, required this.floors, required this.onTapUnit});

  final List<GridFloor> floors;
  final ValueChanged<String> onTapUnit;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final widest = floors.fold(1, (n, f) => max(n, f.units.length));
    const gap = RsSpacing.s1 + 2;
    final numberWidth = 20 * scale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final floor in floors)
          Padding(
            padding: const EdgeInsets.only(bottom: gap),
            child: Row(
              children: [
                SizedBox(
                  width: numberWidth,
                  child: Text(floor.label,
                      style: context.text.labelMedium!
                          .copyWith(color: context.rs.inkMuted)),
                ),
                const SizedBox(width: RsSpacing.s2),
                Expanded(
                  child: LayoutBuilder(builder: (context, box) {
                    // Every floor uses the same columns so flats line up.
                    final fit = max(
                        1, ((box.maxWidth + gap) / (68 * scale + gap)).floor());
                    final columns = min(fit, widest);
                    final width =
                        (box.maxWidth - gap * (columns - 1)) / columns;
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
        Container(
          height: 3,
          margin: EdgeInsets.only(left: numberWidth),
          decoration: BoxDecoration(
              color: context.rs.ink,
              borderRadius: BorderRadius.circular(RsRadius.pill)),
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
      padding: const EdgeInsets.symmetric(
          horizontal: RsSpacing.s2, vertical: RsSpacing.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(code, style: context.text.titleMedium),
          Row(
            children: [
              Icon(s.icon, size: 13, color: s.fg),
              const SizedBox(width: 3),
              Expanded(
                child: Text(_tileWord(context, status),
                    style: context.text.labelMedium!.copyWith(color: s.fg)),
              ),
            ],
          ),
        ],
      ),
    );
    return Semantics(
      label: '$code, ${s.label}',
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      // The fill changes smoothly when rent comes in.
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
            color: vacant ? Colors.transparent : s.bg, borderRadius: radius),
        child: Material(
          type: MaterialType.transparency,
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
