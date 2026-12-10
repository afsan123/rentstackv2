const _bangla = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

enum DigitStyle { latin, bangla }

String toBanglaDigits(String input) => input.replaceAllMapped(
    RegExp('[0-9]'), (m) => _bangla[int.parse(m[0]!)]);

String toLatinDigits(String input) => input.replaceAllMapped(
    RegExp('[০-৯]'), (m) => '${_bangla.indexOf(m[0]!)}');

String localiseDigits(String input, DigitStyle style) =>
    style == DigitStyle.bangla ? toBanglaDigits(input) : input;
