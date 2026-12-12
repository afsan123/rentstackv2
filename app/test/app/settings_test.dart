import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/app/settings.dart';
import 'package:rentstack/core/digits.dart';

void main() {
  test('digits follow the language until the user chooses', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    DigitStyle digits() => c.read(settingsProvider).digits;
    final settings = c.read(settingsProvider.notifier);

    expect(digits(), DigitStyle.bangla); // Bangla is the default language
    settings.setLanguage('en');
    expect(digits(), DigitStyle.latin);
    settings.setLanguage('bn');
    settings.setBanglaDigits(false);
    expect(digits(), DigitStyle.latin);
    settings.setLanguage('en');
    settings.setBanglaDigits(true);
    expect(digits(), DigitStyle.bangla);
  });
}
