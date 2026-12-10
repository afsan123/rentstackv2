import 'package:flutter/material.dart';

import '../theme.dart';

enum RsButtonVariant { primary, tonal, quiet, text, danger }

/// One primary button per screen. A disabled button always says why.
class RsButton extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final c = context.rs;
    final (Color fg, Color bg, Color border) = switch (variant) {
      RsButtonVariant.primary => (c.onAction, c.action, c.action),
      RsButtonVariant.tonal => (c.evergreen, c.evergreenSoft, c.evergreenSoft),
      RsButtonVariant.quiet => (c.ink, Colors.transparent, c.lineStrong),
      RsButtonVariant.text => (c.evergreen, Colors.transparent, Colors.transparent),
      RsButtonVariant.danger => (c.overdue, Colors.transparent, c.overdue),
    };
    final disabled = onPressed == null;
    Widget button = TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: fg,
        backgroundColor: bg,
        // Faded labels were unreadable, so disabled is muted, not transparent.
        disabledForegroundColor: c.inkMuted,
        disabledBackgroundColor:
            variant == RsButtonVariant.text ? bg : c.surfaceSunken,
        // The main action is a little taller than the rest.
        minimumSize: Size(RsSpacing.s7,
            variant == RsButtonVariant.primary ? 52 : RsSpacing.s7),
        padding: const EdgeInsets.symmetric(
            horizontal: RsSpacing.s4, vertical: RsSpacing.s2),
        side: BorderSide(
            color: disabled && variant != RsButtonVariant.text
                ? c.line
                : border),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(RsRadius.md)),
        textStyle: context.text.titleMedium,
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
    if (block) button = SizedBox(width: double.infinity, child: button);
    if (!disabled || disabledReason == null) return button;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        button,
        const SizedBox(height: RsSpacing.s1),
        Text(disabledReason!,
            style: context.text.bodySmall!.copyWith(color: c.inkMuted),
            textAlign: TextAlign.center),
      ],
    );
  }
}
