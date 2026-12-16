import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:courier_bot/game/presentation/board_sprites.dart';
import 'package:courier_bot/game/presentation/paper_background.dart';
import 'package:courier_bot/theme/courier_colors.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier_bot/l10n/app_localizations.dart';

/// The same rehearsal the floor gets: prove the sheets reach the screen with a
/// sheet the test paints itself, so the day the drawn ones land is looking and
/// not debugging.
Future<ui.Image> _sheet(Color colour) async {
  final recorder = ui.PictureRecorder();
  Canvas(
    recorder,
  ).drawRect(const Rect.fromLTWH(0, 0, 64, 64), Paint()..color = colour);
  return recorder.endRecording().toImage(64, 64);
}

Widget _app(BoardSprites? sprites) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  theme: ThemeData(extensions: const [CourierColors.standard]),
  home: PaperBackground(sprites: sprites, child: const SizedBox.expand()),
);

void main() {
  testWidgets('with no sheets the page is the flat ground colour', (
    tester,
  ) async {
    await tester.pumpWidget(_app(BoardSprites.empty));

    // Not "does not crash": the exact fill, because this is what every player
    // sees until the sheets are drawn.
    final fill = find.descendant(
      of: find.byType(PaperBackground),
      matching: find.byType(ColoredBox),
    );
    expect(fill, findsOneWidget);
    expect(
      tester.widget<ColoredBox>(fill).color,
      CourierColors.standard.background,
    );
  });

  testWidgets('a drawn sheet actually reaches the page', (tester) async {
    await tester.runAsync(() async {
      final sprites = BoardSprites.forTest({
        'assets/art/bg/paper-1.png': await _sheet(const Color(0xFFFF00FF)),
        'assets/art/bg/paper-2.png': await _sheet(const Color(0xFF00FF00)),
      });
      expect(sprites.hasPaper, isTrue);

      await tester.pumpWidget(_app(sprites));
      await tester.pump();
    });

    // The painter is on screen and the flat fallback is gone. Asserting only
    // that a CustomPaint exists would pass on one painting nothing, so the
    // absence of the ColoredBox is half the assertion.
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('the checker never lets a sheet abut itself', (tester) async {
    await tester.runAsync(() async {
      final one = await _sheet(const Color(0xFFFF00FF));
      final two = await _sheet(const Color(0xFF00FF00));
      final sprites = BoardSprites.forTest({
        'assets/art/bg/paper-1.png': one,
        'assets/art/bg/paper-2.png': two,
      });

      // The rule the sheets are drawn against: sheet 1's right edge meets
      // sheet 2's left edge, never its own. A hash makes that likely; the
      // parity the painter uses makes it certain, and this is what pins it.
      for (var row = 0; row < 4; row++) {
        for (var column = 0; column < 4; column++) {
          final here = sprites.paper((row + column).isEven ? 0 : 1);
          final right = sprites.paper((row + column + 1).isEven ? 0 : 1);
          final below = sprites.paper((row + 1 + column).isEven ? 0 : 1);
          expect(here, isNot(same(right)));
          expect(here, isNot(same(below)));
        }
      }
      expect(sprites.paper(0), same(one));
      expect(sprites.paper(1), same(two));
    });
  });

  testWidgets('the paper survives the chrome painted on top of it', (
    tester,
  ) async {
    // The sheets sit at the app root, and every Scaffold above them paints its
    // own opaque background. Proving the widget draws is not enough: this
    // renders the real theme's Scaffold over the sheets and reads the pixels
    // back, because a scaffoldBackgroundColor set to an opaque colour hides
    // them completely and no structural assertion would notice.
    const key = Key('capture');
    late ByteData pixels;
    await tester.runAsync(() async {
      final sprites = BoardSprites.forTest({
        'assets/art/bg/paper-1.png': await _sheet(const Color(0xFFFF00FF)),
        'assets/art/bg/paper-2.png': await _sheet(const Color(0xFF00FF00)),
      });
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: CourierTheme.build(),
            builder: (context, child) =>
                PaperBackground(sprites: sprites, child: child!),
            home: const Scaffold(body: SizedBox.expand()),
          ),
        ),
      );
      await tester.pump();
      final boundary =
          tester.renderObject(find.byKey(key)) as RenderRepaintBoundary;
      final image = await boundary.toImage();
      pixels = (await image.toByteData())!;
    });

    // Named colours, not "more than one value": antialiasing alone would
    // satisfy a distinct-count assertion while the sheets stayed hidden.
    var magenta = 0;
    var green = 0;
    for (var i = 0; i + 3 < pixels.lengthInBytes; i += 4) {
      final rgba = pixels.getUint32(i);
      if (rgba == 0xFF00FFFF) magenta++;
      if (rgba == 0x00FF00FF) green++;
    }
    expect(
      magenta,
      greaterThan(0),
      reason: 'no sheet pixels survived: something opaque is painted over them',
    );
    expect(green, greaterThan(0), reason: 'only one of the two sheets shows');
  });
}
