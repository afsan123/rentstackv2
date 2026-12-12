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
///
/// The bar answers a tap first: it starts its own animation on the next frame
/// and only then tells the router, so the pill never waits for a heavy page.
class RsNavDock extends StatefulWidget {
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
  State<RsNavDock> createState() => _RsNavDockState();
}

class _RsNavDockState extends State<RsNavDock> {
  /// What the bar shows. Follows a tap at once, and the router afterwards
  /// (back gestures and deep links change the tab without a tap).
  late int _shown = widget.selectedIndex;

  @override
  void didUpdateWidget(RsNavDock old) {
    super.didUpdateWidget(old);
    if (widget.selectedIndex != old.selectedIndex) {
      _shown = widget.selectedIndex;
    }
  }

  void _select(int i) {
    HapticFeedback.selectionClick();
    setState(() => _shown = i);
    // After this frame has painted the first step of the animation.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onSelected(i);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.rs;
    final dark = Theme.of(context).brightness == Brightness.dark;
    // With large text the pill stops stretching and every tab stacks.
    final largeText = MediaQuery.textScalerOf(context).scale(10) > 13;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 250);
    final count = widget.destinations.length;

    return RepaintBoundary(
      child: SafeArea(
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
              borderRadius: BorderRadius.circular(RsNavDock._radius),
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
              padding: const EdgeInsets.all(RsNavDock._inset),
              child: SizedBox(
                height: RsNavDock._height - RsNavDock._inset,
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
                          start: idleWidth * _shown,
                          width: selectedWidth,
                          top: 0,
                          bottom: 0,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: c.action,
                              borderRadius: BorderRadius.circular(
                                RsNavDock._radius - RsNavDock._inset,
                              ),
                            ),
                          ),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (i, d) in widget.destinations.indexed)
                              AnimatedContainer(
                                duration: duration,
                                curve: Curves.easeOutCubic,
                                width: i == _shown ? selectedWidth : idleWidth,
                                child: _Tab(
                                  index: i,
                                  destination: d,
                                  selected: i == _shown,
                                  stackedOnly: largeText,
                                  duration: duration,
                                  onTap: () => _select(i),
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
      ),
    );
  }
}

/// One tab. "Icon above a small name" and "icon beside the name" are two
/// layers that crossfade with the width animation, so the content never snaps
/// or gets squeezed. Each layer is only in the tree while it is visible.
class _Tab extends StatelessWidget {
  const _Tab({
    required this.index,
    required this.destination,
    required this.selected,
    required this.stackedOnly,
    required this.duration,
    required this.onTap,
  });

  final int index;
  final RsDestination destination;
  final bool selected;

  /// Large text: the tab never goes side by side.
  final bool stackedOnly;
  final Duration duration;
  final VoidCallback onTap;

  Widget _layer(Widget child) => Center(
    // Shrinks rather than clips for a long name in a narrow tab.
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: RsSpacing.s1),
        child: child,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = context.rs;
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2);
    return Semantics(
      label: destination.label,
      selected: selected,
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        key: Key('dock-tab-$index'),
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: selected ? 1 : 0),
          duration: duration,
          curve: Curves.easeOutCubic,
          builder: (context, t, _) {
            // The old layout is gone before the tab is wide enough for the
            // new one, so the two never overlap and nothing is squeezed.
            final stackedOpacity = stackedOnly
                ? 1.0
                : (1 - t / 0.4).clamp(0.0, 1.0);
            final rowOpacity = stackedOnly
                ? 0.0
                : ((t - 0.6) / 0.4).clamp(0.0, 1.0);
            final stackedColor = Color.lerp(c.inkMuted, c.onAction, t)!;
            return Stack(
              children: [
                if (stackedOpacity > 0)
                  Positioned.fill(
                    child: Opacity(
                      key: Key('tab-stacked-$index'),
                      opacity: stackedOpacity,
                      child: _layer(
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              stackedOnly && selected
                                  ? destination.selectedIcon
                                  : destination.icon,
                              size: 21,
                              color: stackedColor,
                            ),
                            Text(
                              destination.label,
                              maxLines: 1,
                              textScaler: scaler,
                              style: context.text.labelMedium!.copyWith(
                                color: stackedColor,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (rowOpacity > 0)
                  Positioned.fill(
                    child: Opacity(
                      key: Key('tab-row-$index'),
                      opacity: rowOpacity,
                      child: _layer(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              destination.selectedIcon,
                              size: 22,
                              color: c.onAction,
                            ),
                            const SizedBox(width: RsSpacing.s2),
                            Text(
                              destination.label,
                              maxLines: 1,
                              textScaler: scaler,
                              style: context.text.labelLarge!.copyWith(
                                color: c.onAction,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
