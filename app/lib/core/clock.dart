import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The demo runs on a fixed date so seeded bills stay meaningful.
final demoToday = DateTime(2026, 12, 9, 10, 30);

final clockProvider = Provider<DateTime Function()>((ref) => () => demoToday);

/// Real elapsed time, for idle timeouts. The demo date above never moves.
final idleClockProvider =
    Provider<DateTime Function()>((ref) => DateTime.now);
