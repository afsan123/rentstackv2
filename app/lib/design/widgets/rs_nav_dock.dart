import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'rs_column.dart';

class RsDestination {
  const RsDestination(this.icon, this.selectedIcon, this.label);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// A bottom bar that floats above the content. The current tab is a green
/// pill that slides between positions; every tab keeps its name.
class RsNavDock extends StatelessWidget {
  const RsNavDock({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<RsDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _height = 64.0;
  static const _radius = 28.0;
  static const _inset = 6.0;

  @override
  Widget build(BuildContext context) {
    final c = context.rs;
    final dark = Theme.of(context).brightness == Brightness.dark;
    // With large text the pill stops stretching and every tab stacks.
    final largeText = MediaQuery.textScalerOf(context).scale(10) > 13;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 250);
    final count = destinations.length;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: RsSpacing.s3),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal:
              RsSpacing.s4 + RsColumn.gutter(context, RsColumn.maxDockWidth),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(_radius),
            border: Border.all(color: c.line),
            boxShadow: [
              BoxShadow(
                color: c.scrim.withValues(alpha: dark ? 0.4 : 0.12),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(_inset),
            child: SizedBox(
              height: _height - _inset,
              child: LayoutBuilder(
                builder: (context, box) {
                  final selectedWidth = largeText
                      ? box.maxWidth / count
                      : box.maxWidth * 0.37;
                  final idleWidth =
                      (box.maxWidth - selectedWidth) / (count - 1);
                  return Stack(
                    children: [
                      AnimatedPositionedDirectional(
                        duration: duration,
                        curve: Curves.easeOutCubic,
                        start: idleWidth * selectedIndex,
                        width: selectedWidth,
                        top: 0,
                        bottom: 0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.action,
                            borderRadius: BorderRadius.circular(
                              _radius - _inset,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (i, d) in destinations.indexed)
                            AnimatedContainer(
                              duration: duration,
                              curve: Curves.easeOutCubic,
                              width: i == selectedIndex
                                  ? selectedWidth
                                  : idleWidth,
                              child: _Tab(
                                destination: d,
                                selected: i == selectedIndex,
                                sideBySide: i == selectedIndex && !largeText,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  onSelected(i);
                                },
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.destination,
    required this.selected,
    required this.sideBySide,
    required this.onTap,
  });

  final RsDestination destination;
  final bool selected;
  final bool sideBySide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.rs.onAction : context.rs.inkMuted;
    final icon = Icon(
      selected ? destination.selectedIcon : destination.icon,
      size: sideBySide ? 22 : 21,
      color: color,
    );
    final label = Text(
      destination.label,
      maxLines: 1,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
      style: (sideBySide ? context.text.labelLarge! : context.text.labelMedium!)
          .copyWith(color: color, height: 1.25),
    );
    return Semantics(
      label: destination.label,
      selected: selected,
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Center(
          // Shrinks rather than clips while the pill is still resizing.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: RsSpacing.s1),
              child: sideBySide
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        icon,
                        const SizedBox(width: RsSpacing.s2),
                        label,
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [icon, label],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
