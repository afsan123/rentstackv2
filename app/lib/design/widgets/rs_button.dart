import 'package:flutter/material.dart';

import '../theme.dart';

enum RsButtonVariant { primary, tonal, quiet, text, danger }

/// A faint highlight along the top of the main button.
Widget _lightEdge(
        BuildContext context, Set<WidgetState> states, Widget? child) =>
    DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            context.rs.onAction.withValues(alpha: 0.22),
            context.rs.onAction.withValues(alpha: 0.22),
            context.rs.onAction.withValues(alpha: 0),
          ],
          stops: const [0, 0.03, 0.03],
        ),
      ),
      child: child,
    );

/// One primary button per screen. A disabled button always says why.
class RsButton extends StatefulWidget {
  const RsButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = RsButtonVariant.quiet,
    this.block = false,
    this.disabledReason,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final RsButtonVariant variant;
  final bool block;
  final String? disabledReason;

  /// For main actions; step buttons like "Next" stay text only.
  final IconData? icon;

  @override
  State<RsButton> createState() => _RsButtonState();
}

class _RsButtonState extends State<RsButton> {
  final _states = WidgetStatesController();
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _states.addListener(_onStates);
  }

  // Only a press rebuilds: the button also reports "disabled" while building.
  void _onStates() {
    final pressed = _states.value.contains(WidgetState.pressed);
    if (pressed != _pressed) setState(() => _pressed = pressed);
  }

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.rs;
    final variant = widget.variant;
    final (Color fg, Color bg) = switch (variant) {
      RsButtonVariant.primary => (c.onAction, c.action),
      RsButtonVariant.tonal => (c.evergreen, c.evergreenSoft),
      RsButtonVariant.quiet => (c.ink, c.line),
      RsButtonVariant.text => (c.evergreen, Colors.transparent),
      RsButtonVariant.danger => (c.overdue, c.overdueSoft),
    };
    final plain = variant == RsButtonVariant.text;
    final primary = variant == RsButtonVariant.primary;
    final disabled = widget.onPressed == null;
    final still = MediaQuery.disableAnimationsOf(context);
    Widget label = Text(widget.label, textAlign: TextAlign.center);
    if (widget.icon != null) {
      label = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(widget.icon, size: 18),
          const SizedBox(width: RsSpacing.s2),
          Flexible(child: label),
        ],
      );
    }
    Widget button = TextButton(
      onPressed: widget.onPressed,
      statesController: _states,
      // Keeps the light edge inside the pill.
      clipBehavior: Clip.antiAlias,
      style: TextButton.styleFrom(
        foregroundColor: fg,
        backgroundColor: bg,
        // Faded labels were unreadable, so disabled is muted, not transparent.
        disabledForegroundColor: c.inkMuted,
        disabledBackgroundColor: plain ? bg : c.surfaceSunken,
        // The main action is taller than the rest. Short buttons still get
        // a 48 px touch area.
        minimumSize: Size(RsSpacing.s7, primary ? 50 : 40),
        padding: EdgeInsets.symmetric(
            horizontal: primary ? RsSpacing.s5 : RsSpacing.s4,
            vertical: RsSpacing.s2),
        tapTargetSize: MaterialTapTargetSize.padded,
        visualDensity: VisualDensity.standard,
        shadowColor: c.action,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RsRadius.button)),
        // The press shows as a small shrink instead of a ripple.
        splashFactory: NoSplash.splashFactory,
        textStyle: primary
            ? context.text.titleMedium!.copyWith(fontSize: 15)
            : context.text.labelLarge,
      ).copyWith(
        // Only the main action is raised; it settles while pressed.
        elevation: WidgetStateProperty.resolveWith((states) {
          if (!primary || states.contains(WidgetState.disabled)) return 0;
          return states.contains(WidgetState.pressed) ? 1 : 4;
        }),
        backgroundBuilder: primary && !disabled ? _lightEdge : null,
      ),
      child: label,
    );
    if (widget.block) {
      button = SizedBox(width: double.infinity, child: button);
    }
    button = AnimatedScale(
      scale: _pressed && !disabled && !still ? 0.97 : 1,
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOut,
      child: button,
    );
    final reason = widget.disabledReason;
    if (!disabled || reason == null) return button;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        button,
        const SizedBox(height: RsSpacing.s1),
        Text(reason,
            style: context.text.bodySmall!.copyWith(color: c.inkMuted),
            textAlign: TextAlign.center),
      ],
    );
  }
}
