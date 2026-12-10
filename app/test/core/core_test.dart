import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/core/digits.dart';
import 'package:rentstack/core/money.dart';
import 'package:rentstack/core/phone.dart';

void main() {
  test('formats poisha with lakh grouping', () {
    expect(formatTaka(12500000).text, '৳ 1,25,000');
    expect(formatTaka(2250050).text, '৳ 22,500.50');
    expect(formatTaka(1250000000).text, '৳ 1,25,00,000');
    expect(formatTaka(0).text, '৳ 0');
  });

  test('formats Bangla digits', () {
    expect(formatTaka(12500000, digits: DigitStyle.bangla).text, '৳ ১,২৫,০০০');
  });

  test('flags negative as advance without a minus sign', () {
    expect(formatTaka(-500000), (text: '৳ 5,000', negative: true));
  });

  test('converts digits both ways', () {
    expect(toLatinDigits('৪B ১২'), '4B 12');
    expect(toBanglaDigits('4B 12'), '৪B ১২');
  });

  test('parses taka input into poisha', () {
    expect(parseTaka('২৮,৫০০'), 2850000);
    expect(parseTaka('৳ 22,500.5'), 2250050);
    expect(parseTaka('abc'), isNull);
    expect(parseTaka(''), isNull);
    expect(parseTaka('-5'), isNull);
    expect(parseTaka('1.234'), isNull);
  });

  test('normalises phone numbers to E.164', () {
    for (final s in [
      '01712-345678',
      '1712345678',
      '০১৭১২৩৪৫৬৭৮',
      '+880 1712 345678',
    ]) {
      expect(normalizePhone(s), '+8801712345678', reason: s);
    }
    expect(normalizePhone('0171234'), isNull);
    expect(normalizePhone('01212345678'), isNull);
    expect(displayPhone('+8801712345678'), '01712-345678');
  });
}
