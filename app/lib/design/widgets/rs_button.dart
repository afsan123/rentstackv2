import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

enum RsButtonVariant { primary, tonal, quiet, text, danger }

/// One primary button per screen. A disabled button always says why.
///
/// Flat on purpose: a solid fill for the main action, a soft fill or a thin
/// outline for the rest, and the same corner radius as inputs and sheets.
class RsButton extends StatefulWidget {
  const RsButton({
    super.key,
    required this.label,
    this.onPressed,
    this.variant = RsButtonVariant.quiet,
    this.block = false,
    this.disabledReason,
  });

  final String label;
  final VoidCallback? onPressed;
  final RsButtonVariant variant;
  final bool block;
  final String? disabledReason;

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

  // A light tap under the thumb when a live button goes down.
  void _onStates() {
    final pressed = _states.value.contains(WidgetState.pressed);
    if (pressed && !_pressed && widget.onPressed != null) {
      HapticFeedback.lightImpact();
    }
    _pressed = pressed;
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
    final (Color fg, Color bg, Color edge) = switch (variant) {
      RsButtonVariant.primary => (c.onAction, c.action, Colors.transparent),
      RsButtonVariant.tonal => (c.evergreen, c.evergreenSoft, Colors.transparent),
      RsButtonVariant.quiet => (c.ink, Colors.transparent, c.lineStrong),
      RsButtonVariant.text => (c.evergreen, Colors.transparent, Colors.transparent),
      RsButtonVariant.danger => (c.overdue, Colors.transparent, c.overdue),
    };
    final plain = variant == RsButtonVariant.text;
    final primary = variant == RsButtonVariant.primary;
    final disabled = widget.onPressed == null;

    Widget button = TextButton(
      onPressed: widget.onPressed,
      statesController: _states,
      style: TextButton.styleFrom(
        foregroundColor: fg,
        backgroundColor: bg,
        // Faded labels were unreadable, so disabled is muted, not transparent.
        disabledForegroundColor: c.inkMuted,
        disabledBackgroundColor: plain || bg == Colors.transparent
            ? Colors.transparent
            : c.surfaceSunken,
        minimumSize: Size(RsSpacing.s7, primary ? 46 : 38),
        padding: EdgeInsets.symmetric(
          horizontal: primary ? RsSpacing.s5 : RsSpacing.s4,
          vertical: RsSpacing.s1,
        ),
        // The outer box below provides the 48 px touch area.
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
        elevation: 0,
        side: edge == Colors.transparent
            ? BorderSide.none
            : BorderSide(color: disabled ? c.line : edge),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RsRadius.md),
        ),
        // The pressed tint is the whole feedback; no ripple.
        splashFactory: NoSplash.splashFactory,
        textStyle: primary
            ? context.text.titleMedium!.copyWith(fontSize: 15)
            : context.text.labelLarge,
      ),
      child: Text(widget.label, textAlign: TextAlign.center),
    );

    // Short buttons keep a 48 px touch area.
    button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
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
