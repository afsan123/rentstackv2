import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/clock.dart';
import '../../design/theme.dart';

const demoPin = '1234';
const idleLimit = Duration(minutes: 5);
const _signedOut = {'/welcome', '/signin', '/role', '/onboarding'};

/// Staff phones are often shared, so staff mode sits behind a PIN and
/// locks itself after five idle minutes.
class StaffSession extends Notifier<bool> {
  DateTime? _lastActive;

  /// True when unlocked.
  @override
  bool build() => false;

  DateTime get _now => ref.read(idleClockProvider)();

  bool unlock(String pin) {
    if (pin != demoPin) return false;
    _lastActive = _now;
    state = true;
    return true;
  }

  void lock() => state = false;

  void lockIfIdle() {
    final last = _lastActive;
    if (state && last != null && _now.difference(last) >= idleLimit) lock();
  }

  void touch() {
    lockIfIdle();
    if (state) _lastActive = _now;
  }
}

final staffSessionProvider = NotifierProvider<StaffSession, bool>(
  StaffSession.new,
);

/// Covers every staff screen, including pushed ones, while locked.
class StaffLock extends ConsumerStatefulWidget {
  const StaffLock({
    super.key,
    required this.router,
    required this.staff,
    required this.child,
  });

  final GoRouter router;

  /// Whether the current role is staff.
  final bool staff;
  final Widget child;

  @override
  ConsumerState<StaffLock> createState() => _StaffLockState();
}

class _StaffLockState extends ConsumerState<StaffLock> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    widget.router.routerDelegate.addListener(_routeChanged);
    _timer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => ref.read(staffSessionProvider.notifier).lockIfIdle(),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.router.routerDelegate.removeListener(_routeChanged);
    super.dispose();
  }

  /// The router can report a change while it is still building.
  void _routeChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.router.routerDelegate.currentConfiguration.uri.path;
    final active = widget.staff && !_signedOut.contains(path);
    final locked = active && !ref.watch(staffSessionProvider);
    return Listener(
      onPointerDown: active
          ? (_) => ref.read(staffSessionProvider.notifier).touch()
          : null,
      child: Stack(
        children: [
          Offstage(offstage: locked, child: widget.child),
          if (locked) const PinScreen(),
        ],
      ),
    );
  }
}

class PinScreen extends ConsumerStatefulWidget {
  const PinScreen({super.key});

  @override
  ConsumerState<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends ConsumerState<PinScreen> {
  String _pin = '';
  bool _wrong = false;

  void _press(String digit) {
    setState(() {
      _pin += digit;
      _wrong = false;
    });
    if (_pin.length < demoPin.length) return;
    if (!ref.read(staffSessionProvider.notifier).unlock(_pin)) {
      setState(() {
        _pin = '';
        _wrong = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    Widget key(String d) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(RsSpacing.s1 + 2),
        child: TextButton(
          key: Key('pin-$d'),
          style: TextButton.styleFrom(
            minimumSize: const Size(64, 64),
            foregroundColor: context.rs.ink,
            backgroundColor: context.rs.surfaceSunken,
            shape: const CircleBorder(),
          ),
          onPressed: () => _press(d),
          child: Text(d, style: context.text.headlineSmall),
        ),
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(RsSpacing.s5),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                children: [
                  Text(
                    l.pinTitle,
                    style: context.text.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  Text(l.pinHint, style: context.text.bodySmall),
                  const SizedBox(height: RsSpacing.s3),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < demoPin.length; i++)
                        Container(
                          width: RsSpacing.s4,
                          height: RsSpacing.s4,
                          margin: const EdgeInsets.all(RsSpacing.s2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < _pin.length
                                ? context.rs.evergreen
                                : context.rs.line,
                          ),
                        ),
                    ],
                  ),
                  if (_wrong)
                    Text(
                      l.pinWrong,
                      style: context.text.labelLarge!.copyWith(
                        color: context.rs.overdue,
                      ),
                    ),
                  const SizedBox(height: RsSpacing.s3),
                  for (final row in ['123', '456', '789'])
                    Row(children: [for (final d in row.split('')) key(d)]),
                  Row(
                    children: [
                      const Spacer(),
                      key('0'),
                      Expanded(
                        child: IconButton(
                          icon: Icon(
                            Icons.backspace_outlined,
                            semanticLabel: l.pinDelete,
                          ),
                          onPressed: _pin.isEmpty
                              ? null
                              : () => setState(
                                  () =>
                                      _pin = _pin.substring(0, _pin.length - 1),
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
