import 'digits.dart';

export 'digits.dart' show DigitStyle;

/// Money is always integer poisha. 1 taka = 100 poisha.
typedef Poisha = int;

/// Lakh grouping (৳ 1,25,000). The sign is returned separately so callers
/// can word a negative balance as an advance instead of showing a minus.
({String text, bool negative}) formatTaka(Poisha value,
    {DigitStyle digits = DigitStyle.latin}) {
  final abs = value.abs();
  final paisa = abs % 100;
  final taka = '${abs ~/ 100}';
  var grouped = taka;
  if (taka.length > 3) {
    final head = taka.substring(0, taka.length - 3).replaceAllMapped(
        RegExp(r'\B(?=(\d{2})+(?!\d))'), (_) => ',');
    grouped = '$head,${taka.substring(taka.length - 3)}';
  }
  final fraction = paisa == 0 ? '' : '.${'$paisa'.padLeft(2, '0')}';
  return (
    text: '৳ ${localiseDigits('$grouped$fraction', digits)}',
    negative: value < 0,
  );
}

/// Parses typed taka (either digit set, commas allowed) into poisha.
Poisha? parseTaka(String input) {
  final clean = toLatinDigits(input).replaceAll(RegExp(r'[৳,\s]'), '');
  final match = RegExp(r'^(\d{1,10})(?:\.(\d{1,2}))?$').firstMatch(clean);
  if (match == null) return null;
  final fraction = (match[2] ?? '').padRight(2, '0');
  return int.parse(match[1]!) * 100 + int.parse(fraction);
}
