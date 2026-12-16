import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:courier_bot/theme/courier_theme.dart';
import 'package:courier_bot/theme/material_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier_bot/l10n/app_localizations.dart';

void main() {
  // The command key is painted orange, rim and face. It used to carry the same
  // wear marks as a maple one -- a grey-olive catch along the top rim and two
  // near-black ticks past centre. On iron those are light; on warm paint they
  // resolved to about (130, 117, 99), a colourless mid-grey sitting on a
  // saturated orange, and that is what the owner read as a foreign highlight.
  Future<ByteData> pixelsOf(WidgetTester tester, Widget surface) async {
    const key = Key('capture');
    late ByteData bytes;

    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: CourierTheme.build(),
          home: Center(
            child: RepaintBoundary(key: key, child: surface),
          ),
        ),
      );
      await tester.pump();
      final boundary =
          tester.renderObject(find.byKey(key)) as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 4);
      bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    });

    return bytes;
  }

  /// Pixels that are mid-lit and have no colour at all.
  ///
  /// The outline ink and the rims' shades are far darker than this band, and
  /// every colour these surfaces are made of — paint, maple, the cream catch
  /// on a lit face — is well outside it, so the band is empty unless something
  /// grey has been drawn.
  int colourless(ByteData bytes) {
    var found = 0;
    for (var i = 0; i + 3 < bytes.lengthInBytes; i += 4) {
      if (bytes.getUint8(i + 3) < 250) continue;
      final r = bytes.getUint8(i);
      final g = bytes.getUint8(i + 1);
      final b = bytes.getUint8(i + 2);
      final light = (r + g + b) / 3;
      final chroma =
          [r, g, b].reduce((a, v) => a > v ? a : v) -
          [r, g, b].reduce((a, v) => a < v ? a : v);
      if (light > 90 && light < 170 && chroma < 40) found++;
    }
    return found;
  }

  testWidgets('nothing colourless is painted on the command key', (
    tester,
  ) async {
    final bytes = await pixelsOf(
      tester,
      const CourierMaterialSurface(
        tone: CourierSurfaceTone.command,
        radius: 9,
        rimWidth: 5,
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: SizedBox(width: 96, height: 20),
      ),
    );

    expect(
      colourless(bytes),
      0,
      reason: 'a grey mark on an orange key reads as a smudge, not as light',
    );
  });

  testWidgets('a hairline panel carries no wear marks', (tester) async {
    // The console. Its edge is one drawn line, so there is no iron for light
    // to catch on -- the two short segments left on its top border were the
    // marks from when it was a band of iron, and the owner read them as
    // leftovers. The same rule covers a switched-off control, which is flat
    // for the same reason.
    final panel = await pixelsOf(
      tester,
      const CourierMaterialSurface(
        tone: CourierSurfaceTone.shell,
        hairline: true,
        quiet: true,
        radius: 16,
        rimWidth: 1.5,
        padding: EdgeInsets.all(2),
        child: SizedBox(width: 260, height: 60),
      ),
    );

    expect(colourless(panel), 0);
  });

  // There is deliberately no "and maple keeps its wear" test here. Three
  // attempts at one were written and all three passed with the marks deleted
  // entirely: a maple control's rim is iron-coloured and its face is cream, so
  // every band a mark falls into is already populated by the surface itself.
  // A test that cannot fail is worse than none — it reads as cover and is not.
  // What holds the positive half is _milled's own definition and the two tests
  // above, which fail the moment the rule widens to "never draw them".
}
