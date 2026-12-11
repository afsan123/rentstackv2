import 'package:flutter/material.dart';

import '../theme.dart';

enum RsButtonVariant { primary, tonal, quiet, text, danger }

/// One primary button per screen. A disabled button always says why.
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
    final disabled = widget.onPressed == null;
    final still = MediaQuery.disableAnimationsOf(context);
    Widget button = TextButton(
      onPressed: widget.onPressed,
      statesController: _states,
      style: TextButton.styleFrom(
        foregroundColor: fg,
        backgroundColor: bg,
        // Faded labels were unreadable, so disabled is muted, not transparent.
        disabledForegroundColor: c.inkMuted,
        disabledBackgroundColor: plain ? bg : c.surfaceSunken,
        // The main action is a little taller than the rest.
        minimumSize: Size(RsSpacing.s7,
            variant == RsButtonVariant.primary ? 56 : RsSpacing.s7),
        padding: EdgeInsets.symmetric(
            horizontal: plain ? RsSpacing.s4 : RsSpacing.s5,
            vertical: RsSpacing.s2),
        visualDensity: VisualDensity.standard,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RsRadius.button)),
        // The press shows as a small shrink instead of a ripple.
        splashFactory: NoSplash.splashFactory,
        textStyle: context.text.titleMedium,
      ),
      child: Text(widget.label, textAlign: TextAlign.center),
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
