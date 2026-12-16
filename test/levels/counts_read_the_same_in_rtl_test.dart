import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A count is a number, and a number reads the same way everywhere.
///
/// "0 / 13" is a fraction whose parts have no direction of their own: two runs
/// of digits either side of a slash, all of them neutral to the bidi
/// algorithm. Dropped into an Arabic or Urdu paragraph it inherits the
/// paragraph's direction and comes out as "13 / 0" — a player on level zero of
/// thirteen told they are on thirteen of zero.
///
/// So it is isolated. This measures the rendered glyphs rather than the
/// string, because the string was never the thing that was wrong.
///
/// The "P1 x2" badge was isolated alongside it and tested the same way, until
/// the test was checked against the unfixed code and passed: its Latin routine
/// name is a strong left-to-right run that anchors what follows, so the badge
/// was never broken. Both the isolation and the assertion were removed rather
/// than kept as cover that cannot fail.
void main() {
  /// Where a character sits along the line, laid out in [direction].
  double xOf(String rendered, String character, TextDirection direction) {
    final index = rendered.indexOf(character);
    expect(
      index,
      isNonNegative,
      reason: '"$character" is missing from "$rendered"',
    );
    final painter = TextPainter(
      text: TextSpan(text: rendered, style: const TextStyle(fontSize: 14)),
      textDirection: direction,
    )..layout();
    final boxes = painter.getBoxesForSelection(
      TextSelection(baseOffset: index, extentOffset: index + 1),
    );
    expect(boxes, isNotEmpty, reason: 'no glyph box for "$character"');
    return boxes.first.left;
  }

  for (final locale in const [Locale('ar'), Locale('ur')]) {
    testWidgets('${locale.languageCode}: the progress count keeps its order', (
      tester,
    ) async {
      final text = await AppLocalizations.delegate.load(locale);
      // Deliberately lopsided: a symmetric count could not fail.
      final rendered = text.progressCount(4, 50);

      expect(
        xOf(rendered, '4', TextDirection.rtl),
        lessThan(xOf(rendered, '5', TextDirection.rtl)),
        reason:
            'solved-so-far must sit before the total, as it does in every '
            'other language: "$rendered"',
      );
    });
  }

  testWidgets('and a left-to-right reader sees exactly the same order', (
    tester,
  ) async {
    final text = await AppLocalizations.delegate.load(const Locale('en'));
    final count = text.progressCount(4, 50);
    expect(
      xOf(count, '4', TextDirection.ltr),
      lessThan(xOf(count, '5', TextDirection.ltr)),
    );
  });
}
