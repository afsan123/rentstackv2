import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// On a tablet or a wide browser the content stays in one centred column
/// instead of stretching edge to edge. Phones are narrower than the column,
/// so they see no change.
abstract final class RsColumn {
  static const double maxWidth = 600;

  /// Narrow bars, like the bottom dock, use a tighter column.
  static const double maxDockWidth = 420;

  /// The empty space to add on each side of a full-width area.
  static double gutter(BuildContext context, [double max = maxWidth]) =>
      math.max(0.0, (MediaQuery.sizeOf(context).width - max) / 2);
}
