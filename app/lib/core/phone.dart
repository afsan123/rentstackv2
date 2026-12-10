import 'digits.dart';

/// Returns +8801XXXXXXXXX, or null when the input is not a Bangladesh mobile.
String? normalizePhone(String input) {
  var s = toLatinDigits(input).replaceAll(RegExp(r'[\s\-()]'), '');
  if (s.startsWith('+880')) {
    s = s.substring(4);
  } else if (s.startsWith('880')) {
    s = s.substring(3);
  }
  if (s.startsWith('0')) s = s.substring(1);
  return RegExp(r'^1[3-9]\d{8}$').hasMatch(s) ? '+880$s' : null;
}

/// +8801712345678 -> 01712-345678
String displayPhone(String e164) {
  final local = '0${e164.substring(4)}';
  return '${local.substring(0, 5)}-${local.substring(5)}';
}
