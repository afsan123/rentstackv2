import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'core/clock.dart';
import 'core/supabase_config.dart';
import 'data/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var live = false;
  if (!SupabaseConfig.demo) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
      );
      live = true;
    } catch (error) {
      // Without Supabase the app still opens, on demo data.
      debugPrint('Supabase did not start: $error');
    }
  }
  runApp(
    ProviderScope(
      overrides: [
        if (live) ...[
          appModeProvider.overrideWithValue(AppMode.live),
          // The fixed demo date is only for the demo.
          clockProvider.overrideWithValue(DateTime.now),
        ],
      ],
      child: const RentStackApp(),
    ),
  );
}
