import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/design/theme.dart';
import 'package:rentstack/design/widgets/amount_text.dart';
import 'package:rentstack/design/widgets/bill_card.dart';
import 'package:rentstack/design/widgets/rs_button.dart';
import 'package:rentstack/design/widgets/status_chip.dart';
import 'package:rentstack/design/widgets/unit_grid.dart';
import 'package:rentstack/domain/status.dart';

import '../helpers.dart';

void main() {
  for (final lang in ['en', 'bn']) {
    testWidgets('every status shows a word and an icon ($lang)', (
      tester,
    ) async {
      for (final status in UiStatus.values) {
        await pumpHost(tester, StatusChip(status), lang: lang);
        final text = tester.widget<Text>(
          find.descendant(
            of: find.byType(StatusChip),
            matching: find.byType(Text),
          ),
        );
        expect(text.data, isNotEmpty, reason: '$status');
        expect(
          find.descendant(
            of: find.byType(StatusChip),
            matching: find.byType(Icon),
          ),
          findsOneWidget,
        );
      }
    });
  }

  testWidgets('negative amount reads as an advance', (tester) async {
    await pumpHost(tester, const AmountText(-500000), lang: 'bn');
    expect(find.text('অগ্রিম ৳ 5,000'), findsOneWidget);
  });

  testWidgets('digit scope switches to Bangla digits', (tester) async {
    await pumpHost(
      tester,
      const DigitScope(style: DigitStyle.bangla, child: AmountText(12500000)),
    );
    expect(find.text('৳ ১,২৫,০০০'), findsOneWidget);
  });

  testWidgets('disabled button shows its reason', (tester) async {
    await pumpHost(
      tester,
      const RsButton(
        label: 'Send bills',
        variant: RsButtonVariant.primary,
        disabledReason: 'Add a phone number first',
      ),
    );
    expect(find.text('Add a phone number first'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('a disabled primary button stays readable ($brightness)', (
      tester,
    ) async {
      await pumpHost(
        tester,
        const RsButton(label: 'Send code', variant: RsButtonVariant.primary),
        brightness: brightness,
      );
      final style = tester.widget<TextButton>(find.byType(TextButton)).style!;
      const disabled = {WidgetState.disabled};
      final page = Theme.of(tester.element(find.byType(TextButton)))
          .scaffoldBackgroundColor;
      final bg = Color.alphaBlend(
        style.backgroundColor!.resolve(disabled)!,
        page,
      );
      final fg = Color.alphaBlend(
        style.foregroundColor!.resolve(disabled)!,
        bg,
      );
      final a = fg.computeLuminance(), b = bg.computeLuminance();
      final ratio =
          (a > b ? a + 0.05 : b + 0.05) / (a > b ? b + 0.05 : a + 0.05);
      expect(ratio, greaterThanOrEqualTo(3));
    });
  }

  // Flat buttons: height, and whether the button carries an outline.
  const looks = {
    RsButtonVariant.primary: (46.0, false),
    RsButtonVariant.tonal: (38.0, false),
    RsButtonVariant.quiet: (38.0, true),
    RsButtonVariant.danger: (38.0, true),
    RsButtonVariant.text: (38.0, false),
  };
  for (final variant in RsButtonVariant.values) {
    testWidgets('a $variant button is flat with the shared corner radius', (
      tester,
    ) async {
      await pumpHost(
        tester,
        RsButton(label: 'Go', variant: variant, onPressed: () {}),
      );
      final (height, outlined) = looks[variant]!;
      final style = tester.widget<TextButton>(find.byType(TextButton)).style!;
      final shape = style.shape!.resolve({})! as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(RsRadius.md));
      final side = style.side?.resolve({}) ?? BorderSide.none;
      expect(side.width, outlined ? 1 : 0);
      // No shadow and no raised edge.
      expect(style.elevation?.resolve({}) ?? 0, 0);
      expect(
        tester
            .getSize(
              find.descendant(
                of: find.byType(TextButton),
                matching: find.byType(Material),
              ),
            )
            .height,
        height,
      );
      // Short buttons still have a 48 tall touch area.
      expect(
        tester.getSize(find.byType(RsButton)).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        style.textStyle!.resolve({})!.fontSize,
        variant == RsButtonVariant.primary ? 15 : 14,
      );
    });
  }

  testWidgets('a full-width button fills the width', (tester) async {
    await pumpHost(
      tester,
      RsButton(
        label: 'Go',
        variant: RsButtonVariant.primary,
        block: true,
        onPressed: () {},
      ),
    );
    expect(tester.getSize(find.byType(TextButton)).width, 360);
  });

  testWidgets('a long Bangla label fits at 200%', (tester) async {
    await pumpHost(
      tester,
      RsButton(
        label: 'ডিসেম্বর ২০২৬ মাসের বিল সব ভাড়াটিয়াকে পাঠান',
        variant: RsButtonVariant.primary,
        block: true,
        onPressed: () {},
      ),
      lang: 'bn',
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a button taps once and never moves', (tester) async {
    var taps = 0;
    await pumpHost(
      tester,
      RsButton(
        label: 'Go',
        variant: RsButtonVariant.primary,
        onPressed: () => taps++,
      ),
    );
    final rest = tester.getTopLeft(find.byType(TextButton));
    final press = await tester.press(find.text('Go'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(TextButton)), rest);
    await press.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('unit tile is announced as code and status and is tappable', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    String? tapped;
    await pumpHost(
      tester,
      UnitGrid(
        floors: const [
          GridFloor('4', [('4B', UiStatus.paid)]),
        ],
        onTapUnit: (code) => tapped = code,
      ),
    );
    expect(find.bySemanticsLabel('4B, Paid'), findsOneWidget);
    await tester.tap(find.text('4B'));
    expect(tapped, '4B');
    handle.dispose();
  });

  testWidgets('a three-flat floor stays on one row on a phone', (tester) async {
    await pumpHost(
      tester,
      Padding(
        padding: const EdgeInsets.all(16),
        child: UnitGrid(
          floors: const [
            GridFloor('4', [
              ('4A', UiStatus.paid),
              ('4B', UiStatus.waiting),
              ('4C', UiStatus.overdue),
            ]),
          ],
          onTapUnit: (_) {},
        ),
      ),
      lang: 'bn',
    );
    final tops = {
      for (final code in ['4A', '4B', '4C'])
        tester.getTopLeft(find.text(code)).dy,
    };
    expect(tops, hasLength(1));
    // Tiles use the short word; the full one is for screen readers.
    expect(find.text('যাচাই বাকি'), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('bill card and grid fit Bangla at 200% ($brightness)', (
      tester,
    ) async {
      await pumpHost(
        tester,
        Column(
          children: [
            const BillCard(
              unit: 'ইউনিট ৪বি',
              tenant: 'মোহাম্মদ আব্দুর রহমান চৌধুরী',
              period: 'ডিসেম্বরের ভাড়া · শেষ তারিখ ৫ জানুয়ারি',
              amount: 1250000000,
              status: UiStatus.waiting,
            ),
            UnitGrid(
              floors: const [
                GridFloor('৪ তলা', [
                  ('4A', UiStatus.waiting),
                  ('4B', UiStatus.partial),
                  ('4C', UiStatus.vacant),
                ]),
              ],
              onTapUnit: (_) {},
            ),
          ],
        ),
        lang: 'bn',
        textScale: 2,
        brightness: brightness,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
