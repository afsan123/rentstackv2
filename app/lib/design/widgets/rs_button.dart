import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

enum RsButtonVariant { primary, tonal, quiet, text, danger }

/// One primary button per screen. A disabled button always says why.
///
/// The face sits on a darker ledge and sinks onto it while pressed.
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

  /// Pressed on the empty margin that makes up the 48 px touch area.
  bool _marginDown = false;

  @override
  void initState() {
    super.initState();
    _states.addListener(_onStates);
  }

  // Only a press rebuilds: the button also reports "disabled" while building.
  void _onStates() {
    final pressed = _states.value.contains(WidgetState.pressed);
    if (pressed == _pressed) return;
    if (pressed && widget.onPressed != null) HapticFeedback.lightImpact();
    setState(() => _pressed = pressed);
  }

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  void _margin(bool down) {
    if (_marginDown != down) setState(() => _marginDown = down);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.rs;
    final variant = widget.variant;
    final (Color fg, Color bg, Color? ledgeColor) = switch (variant) {
      RsButtonVariant.primary => (c.onAction, c.action, c.actionLedge),
      RsButtonVariant.tonal => (c.evergreen, c.evergreenSoft, c.tonalLedge),
      RsButtonVariant.quiet => (c.ink, c.line, Color.lerp(c.line, c.ink, 0.14)),
      RsButtonVariant.text => (c.evergreen, Colors.transparent, null),
      RsButtonVariant.danger => (
        c.overdue,
        c.overdueSoft,
        Color.lerp(c.overdueSoft, c.overdue, 0.25),
      ),
    };
    final plain = variant == RsButtonVariant.text;
    final primary = variant == RsButtonVariant.primary;
    final disabled = widget.onPressed == null;
    final still = MediaQuery.disableAnimationsOf(context);
    // The ledge is reserved even when disabled, so nothing shifts.
    final ledge = plain ? 0.0 : (primary ? 3.0 : 2.0);
    final sunk = (_pressed || _marginDown) && !disabled;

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
    final face = TextButton(
      onPressed: widget.onPressed,
      statesController: _states,
      style: TextButton.styleFrom(
        foregroundColor: fg,
        backgroundColor: bg,
        // Faded labels were unreadable, so disabled is muted, not transparent.
        disabledForegroundColor: c.inkMuted,
        disabledBackgroundColor: plain ? bg : c.surfaceSunken,
        // The main action is taller than the rest.
        minimumSize: Size(RsSpacing.s7, primary ? 46 : 36),
        padding: EdgeInsets.symmetric(
          horizontal: primary ? RsSpacing.s5 : RsSpacing.s4,
          vertical: RsSpacing.s1,
        ),
        // The outer box below provides the 48 px touch area.
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RsRadius.button),
        ),
        // The press shows as the sink, not a ripple.
        splashFactory: NoSplash.splashFactory,
        textStyle: primary
            ? context.text.titleMedium!.copyWith(fontSize: 15)
            : context.text.labelLarge,
      ),
      child: label,
    );

    Widget button = Stack(
      // A full-width button needs the face to fill it, not shrink to its label.
      fit: StackFit.passthrough,
      children: [
        if (ledgeColor != null && !disabled)
          Positioned.fill(
            top: ledge,
            child: DecoratedBox(
              key: const Key('rs-ledge'),
              decoration: BoxDecoration(
                color: ledgeColor,
                borderRadius: BorderRadius.circular(RsRadius.button),
              ),
            ),
          ),
        AnimatedPadding(
          duration: still ? Duration.zero : const Duration(milliseconds: 70),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(
            top: sunk ? ledge : 0,
            bottom: sunk ? 0 : ledge,
          ),
          child: face,
        ),
      ],
    );
    // Short buttons keep a 48 px touch area; a press on the margin counts too.
    button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapDown: (_) => _margin(true),
      onTapUp: (_) => _margin(false),
      onTapCancel: () => _margin(false),
      onTap: widget.onPressed,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: widget.block
            ? Center(
                heightFactor: 1,
                child: SizedBox(width: double.infinity, child: button),
              )
            : Align(widthFactor: 1, heightFactor: 1, child: button),
      ),
    );
    final reason = widget.disabledReason;
    if (!disabled || reason == null) return button;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        button,
        const SizedBox(height: RsSpacing.s1),
        Text(
          reason,
          style: context.text.bodySmall!.copyWith(color: c.inkMuted),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
