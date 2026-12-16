import 'package:courier_bot/theme/courier_colors.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:courier_bot/theme/material_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier_bot/l10n/app_localizations.dart';

void main() {
  Future<void> pumpSurface(
    WidgetTester tester,
    Widget surface, {
    Size size = const Size(320, 180),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: Center(child: surface),
      ),
    );
    await tester.pump();
  }

  testWidgets('V02 surface paints every semantic face on compact geometry', (
    tester,
  ) async {
    await pumpSurface(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final tone in CourierSurfaceTone.values)
            SizedBox(
              width: 180,
              height: 28,
              child: CourierMaterialSurface(
                tone: tone,
                radius: 10,
                rimWidth: 3,
                quiet: true,
                child: SizedBox.expand(),
              ),
            ),
        ],
      ),
      // Tall enough for one row per tone, so adding a tone does not fail here
      // for the wrong reason.
      size: Size(320, 40.0 * CourierSurfaceTone.values.length),
    );

    expect(
      find.byType(CourierMaterialSurface),
      findsNWidgets(CourierSurfaceTone.values.length),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'press surface exposes the darker face state without owning tap',
    (tester) async {
      var taps = 0;
      await pumpSurface(
        tester,
        SizedBox(
          width: 160,
          height: 52,
          child: CourierPressSurface(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => taps += 1,
                child: const Center(child: Text('Forward')),
              ),
            ),
          ),
        ),
      );

      var face = tester.widget<CourierMaterialSurface>(
        find.byType(CourierMaterialSurface),
      );
      expect(face.pressed, isFalse);

      final gesture = await tester.startGesture(
        tester.getCenter(find.text('Forward')),
      );
      await tester.pump();
      face = tester.widget<CourierMaterialSurface>(
        find.byType(CourierMaterialSurface),
      );
      expect(face.pressed, isTrue);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(taps, 1);
    },
  );

  group('fasteners sit on the corner arc', () {
    // The construction, not the pixels: a screw goes on the centre of the
    // corner arc, which is the one point equidistant from both edges. The old
    // placement was a fixed drop from each edge that ignored the radius, and
    // nothing caught it because nothing asserted where they went.
    const body = Rect.fromLTWH(0, 0, 300, 96);

    test('each centre is the corner arc centre', () {
      const corner = 14.0;
      const inset = 5.0;
      final centres = CourierMaterialSurface.fastenerCentres(
        body,
        corner,
        inset,
      );
      expect(centres, hasLength(4));
      expect(centres[0], const Offset(corner, corner));
      expect(centres[1], const Offset(300 - corner, corner));
      expect(centres[2], const Offset(corner, 96 - corner));
      expect(centres[3], const Offset(300 - corner, 96 - corner));
      for (final centre in centres) {
        expect(
          (centre.dx - body.left).abs() == (centre.dy - body.top).abs() ||
              (body.right - centre.dx).abs() == (centre.dy - body.top).abs() ||
              (centre.dx - body.left).abs() ==
                  (body.bottom - centre.dy).abs() ||
              (body.right - centre.dx).abs() == (body.bottom - centre.dy).abs(),
          isTrue,
          reason: 'a fastener is the same distance from both of its edges',
        );
      }
    });

    test('the head fits inside the face corner it sits in', () {
      const corner = 14.0;
      const inset = 5.0;
      final centres = CourierMaterialSurface.fastenerCentres(
        body,
        corner,
        inset,
      );
      // The face arc is concentric with the outer one and this much smaller.
      const faceRadius = corner - inset;
      expect(centres, isNotEmpty);
      expect(
        CourierMaterialSurface.fastenerHead +
            CourierMaterialSurface.fastenerClearance,
        lessThanOrEqualTo(faceRadius),
      );
    });

    test('a corner too tight for a head carries none', () {
      expect(
        CourierMaterialSurface.fastenerCentres(body, 6, 5),
        isEmpty,
        reason: 'crumbs of metal in a tight corner are worse than a plain one',
      );
    });

    test('the two panels that carry fasteners have corners that hold them', () {
      // Their radii and rim widths, from the two call sites that pass
      // fasteners: true. A radius change that quietly drops the screws should
      // fail here rather than on somebody's screen.
      for (final (name, corner, rimWidth) in [
        ('game header', 12.0, 3.0),
        ('level list header', 14.0, 5.0),
      ]) {
        expect(
          CourierMaterialSurface.fastenerCentres(body, corner, rimWidth),
          hasLength(4),
          reason: '$name lost its fasteners',
        );
      }
    });
  });

  test('V02 material tokens remain distinct from semantic ink', () {
    const colors = CourierColors.standard;
    expect(colors.chromeRim, isNot(colors.outline));
    expect(colors.chromeFace, isNot(colors.surface));
    expect(
      colors.chromeRimShadow.computeLuminance(),
      lessThan(colors.chromeRim.computeLuminance()),
    );
    expect(
      colors.chromeFaceHighlight.computeLuminance(),
      greaterThan(colors.chromeFaceShade.computeLuminance()),
    );
  });
}
