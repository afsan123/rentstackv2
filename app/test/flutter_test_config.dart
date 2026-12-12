import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Load the real fonts so overflow tests measure real Bangla text.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (family, files) in [
    ('NotoSansBengali', ['noto-sans-bengali-bengali-400-normal', 'noto-sans-bengali-bengali-600-normal']),
    ('Inter', ['inter-latin-400-normal', 'inter-latin-600-normal']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(Future.value(
          ByteData.sublistView(File('assets/fonts/$f.ttf').readAsBytesSync())));
    }
    await loader.load();
  }
  await testMain();
}
