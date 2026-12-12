import 'package:flutter/material.dart';

import '../../core/money.dart';
import '../theme.dart';

export '../../core/digits.dart' show toBanglaDigits;
export '../../core/money.dart';

/// The user's digit setting, provided once at the top of the app.
class DigitScope extends InheritedWidget {
  const DigitScope({super.key, required this.style, required super.child});

  final DigitStyle style;

  static DigitStyle of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DigitScope>()?.style ??
      DigitStyle.latin;

  @override
  bool updateShouldNotify(DigitScope old) => old.style != style;
}

/// Amount as a sentence-safe string: "৳ 5,000" or "Advance ৳ 5,000".
String takaLabel(BuildContext context, Poisha value) {
  final f = formatTaka(value, digits: DigitScope.of(context));
  return f.negative ? context.l10n.advanceAmount(f.text) : f.text;
}

enum AmountSize { hero, title, body }

/// The only way money appears in the UI.
class AmountText extends StatelessWidget {
  const AmountText(this.value, {super.key, this.size = AmountSize.body});

  final Poisha value;
  final AmountSize size;

  @override
  Widget build(BuildContext context) {
    final base = switch (size) {
      AmountSize.hero => context.text.displaySmall!,
      AmountSize.title => context.text.titleLarge!,
      AmountSize.body => context.text.titleMedium!,
    };
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        takaLabel(context, value),
        maxLines: 1,
        style: base.copyWith(
          fontFeatures: rsTabular,
          color: value < 0 ? context.rs.paid : context.rs.ink,
        ),
      ),
    );
  }
}
