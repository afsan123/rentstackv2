import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme.dart';

/// On a screen with nowhere to go back to, the first back shows a hint and a
/// second one inside two seconds leaves the app, so one stray swipe doesn't.
class ExitOnDoubleBack extends StatefulWidget {
  const ExitOnDoubleBack({
    super.key,
    required this.child,
    this.enabled = true,
    this.bottomMargin = 96,
  });

  final Widget child;
  final bool enabled;

  /// Keeps the hint above a floating bottom bar.
  final double bottomMargin;

  @override
  State<ExitOnDoubleBack> createState() => _ExitOnDoubleBackState();
}

class _ExitOnDoubleBackState extends State<ExitOnDoubleBack> {
  static const _window = Duration(seconds: 2);
  bool _armed = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _first() {
    setState(() => _armed = true);
    _timer?.cancel();
    _timer = Timer(_window, () {
      if (mounted) setState(() => _armed = false);
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.exitHint),
          duration: _window,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.fromLTRB(
            RsSpacing.s4,
            0,
            RsSpacing.s4,
            widget.bottomMargin,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    // Always the same widget, enabled or not: if the child moved a level when
    // `enabled` flipped, Flutter would rebuild it and lose its state (the tab
    // bar's switch animation, for one). Disabled, back simply goes through.
    return PopScope(
      canPop: !widget.enabled || _armed,
      onPopInvokedWithResult: (didPop, _) {
        // Every guard on a screen hears a blocked back, so check our own.
        if (!didPop && widget.enabled && !_armed) _first();
      },
      child: widget.child,
    );
  }
}

/// Asks before closing a form that has typed text in it.
class DiscardGuard extends StatelessWidget {
  const DiscardGuard({
    super.key,
    required this.dirty,
    required this.fallback,
    required this.child,
  });

  final bool dirty;

  /// Where to go when there is no screen to go back to.
  final String fallback;
  final Widget child;

  Future<void> _ask(BuildContext context) async {
    final l = context.l10n;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.discardTitle),
        content: Text(l.discardBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.keepEditing),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.discard),
          ),
        ],
      ),
    );
    if (discard == true && context.mounted) {
      context.canPop() ? context.pop() : context.go(fallback);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !dirty,
    onPopInvokedWithResult: (didPop, _) {
      // Another guard may be the one blocking; only act on our own.
      if (!didPop && dirty) _ask(context);
    },
    child: child,
  );
}
