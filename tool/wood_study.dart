// Developer-only study. Not part of the automated CI suite.
//
//   flutter test --update-goldens tool/wood_study.dart
//
// Renders a matrix of maple grain treatments so intensity and contrast can be
// chosen by looking rather than by argument. Each cell shows the same grain at
// panel size and at button size, because the two disagree: a treatment that
// reads as timber across a header can be a smudge on a 100 dp key.
import 'dart:io';
import 'dart:math' as math;

import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/theme/command_glyph.dart';
import 'package:courier_bot/theme/courier_colors.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:courier_bot/theme/material_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadFonts() async {
  final binDir = File(Platform.resolvedExecutable).parent;
  final fonts = Directory(
    '${binDir.parent.parent.parent.path}/artifacts/material_fonts',
  );
  if (!fonts.existsSync()) return;
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(
        Future.value(
          ByteData.view(File('${fonts.path}/$file').readAsBytesSync().buffer),
        ),
      );
    }
    await loader.load();
  }

  await load('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf']);
  await load('FlutterTest', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf']);
}

/// A deterministic generator. `Random` would reshuffle the sheet on every run
/// and make two variants impossible to compare.
class _Lcg {
  _Lcg(this._state);
  int _state;
  double next() {
    _state = (_state * 1664525 + 1013904223) & 0x7fffffff;
    return _state / 0x7fffffff;
  }
}

/// How much grain, and how hard.
class GrainSpec {
  const GrainSpec({required this.detail, required this.contrast});

  /// How much structure there is: line count, pores, rays.
  final double detail;

  /// How far apart the darkest and faintest lines sit.
  final double contrast;
}

/// The grain as it ships today: three to six wide waves in one weight.
void paintCurrentGrain(
  Canvas canvas,
  Rect rect,
  CourierColors colors,
  int seed,
) {
  final count = math.max(3, math.min(6, (rect.height / 14).round()));
  final grain = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = math.max(0.55, math.min(1.15, rect.height / 62))
    ..color = colors.chromeGrain.withValues(alpha: 0.16);
  for (var i = 0; i < count; i++) {
    final phase = ((seed * 17 + i * 29) % 13) / 13;
    final y = rect.top + rect.height * (0.16 + i * 0.68 / count);
    final rise = rect.height * (0.035 + phase * 0.035);
    canvas.drawPath(
      Path()
        ..moveTo(rect.left - 3, y)
        ..cubicTo(
          rect.left + rect.width * 0.20,
          y - rise,
          rect.left + rect.width * 0.31,
          y + rise,
          rect.left + rect.width * 0.51,
          y,
        )
        ..cubicTo(
          rect.left + rect.width * 0.69,
          y - rise * 0.8,
          rect.left + rect.width * 0.82,
          y + rise,
          rect.right + 3,
          y - rise * 0.15,
        ),
      grain,
    );
  }
}

/// Grain built the way sawn timber is: mostly fine boundaries with a few strong
/// ones, spaced unevenly, with pores along them and one pale ray across.
void paintGrain(
  Canvas canvas,
  Rect rect,
  CourierColors colors,
  GrainSpec spec,
  int seed,
) {
  final rnd = _Lcg(seed * 7919 + 13);
  final lines = (5 + spec.detail * 13).round();
  final gap = rect.height * 0.9 / lines;
  final base = 0.045 + spec.contrast * 0.055;

  // A pale ray across the grain. Timber is not only darker lines on a flat
  // ground; some of it is lighter than the ground.
  if (spec.detail > 0.45) {
    final ray = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = rect.height * 0.16
      ..color = colors.chromeCatch.withValues(alpha: 0.05 + spec.detail * 0.05);
    final ry = rect.top + rect.height * (0.28 + rnd.next() * 0.4);
    canvas.drawPath(
      Path()
        ..moveTo(rect.left - 4, ry)
        ..quadraticBezierTo(
          rect.center.dx,
          ry - rect.height * 0.06,
          rect.right + 4,
          ry + rect.height * 0.03,
        ),
      ray,
    );
  }

  var y = rect.top + rect.height * 0.05;
  for (var i = 0; i < lines; i++) {
    final jitter = (rnd.next() - 0.5) * gap * 0.8;
    final at = y + jitter;
    y += gap;
    if (at < rect.top || at > rect.bottom) continue;

    // Roughly one boundary in four is a latewood line: darker and heavier. The
    // rest are the fine ones between, and that ratio is what stops a panel
    // reading as ruled paper.
    final strong = rnd.next() < 0.26;
    final alpha = strong
        ? base * (1.5 + spec.contrast * 1.4)
        : base * (0.35 + rnd.next() * 0.5);
    final width = strong
        ? math.max(0.8, rect.height / 70) * (1 + spec.contrast * 0.8)
        : math.max(0.5, rect.height / 110);

    // Shallow. The shipped grain rises up to 7% of the panel's height, which at
    // button size is a visible wave; a board's figure drifts, it does not
    // undulate.
    final rise = rect.height * (0.008 + rnd.next() * 0.022);
    final sign = rnd.next() < 0.5 ? -1.0 : 1.0;
    canvas.drawPath(
      Path()
        ..moveTo(rect.left - 4, at)
        ..cubicTo(
          rect.left + rect.width * 0.28,
          at + rise * sign,
          rect.left + rect.width * 0.46,
          at - rise * sign,
          rect.left + rect.width * 0.62,
          at + rise * 0.3 * sign,
        )
        ..cubicTo(
          rect.left + rect.width * 0.78,
          at + rise * sign,
          rect.left + rect.width * 0.9,
          at - rise * 0.6 * sign,
          rect.right + 4,
          at,
        ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width
        ..color = colors.chromeGrain.withValues(alpha: alpha.clamp(0.0, 1.0)),
    );

    // Pores sit on the strong boundaries, which is where they are in the wood.
    if (strong && spec.detail > 0.3) {
      final pores = (spec.detail * 7).round();
      final pore = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width * 0.9
        ..color = colors.chromeGrain.withValues(
          alpha: (alpha * 1.5).clamp(0.0, 1.0),
        );
      for (var p = 0; p < pores; p++) {
        final px = rect.left + rect.width * rnd.next();
        final len = rect.width * (0.01 + rnd.next() * 0.03);
        canvas.drawLine(
          Offset(px, at + (rnd.next() - 0.5) * width),
          Offset(px + len, at + (rnd.next() - 0.5) * width),
          pore,
        );
      }
    }
  }
}

/// The grain as it now ships: everything measured from a constant pitch so the
/// figure is the same size on a key and on the console.
///
/// A copy of `_drawMaple`, which is private. It is here to compare face
/// lighting against, and if the two ever disagree this file is the wrong one.
void paintShippedGrain(
  Canvas canvas,
  Rect rect,
  CourierColors colors,
  int seed,
) {
  const pitch = 3.4;
  final random = _Lcg(seed * 7919 + 13);
  final rays = math.max(1, (rect.height / pitch / 18).round());
  for (var r = 0; r < rays; r++) {
    final rayY =
        rect.top + rect.height * ((r + 0.28 + random.next() * 0.44) / rays);
    canvas.drawPath(
      Path()
        ..moveTo(rect.left - 4, rayY)
        ..quadraticBezierTo(
          rect.center.dx,
          rayY - pitch * 1.2,
          rect.right + 4,
          rayY + pitch * 0.6,
        ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = pitch * 3.2
        ..color = colors.chromeCatch.withValues(alpha: 0.10),
    );
  }
  final lines = math.max(3, (rect.height * 0.92 / pitch).round());
  var slot = rect.top + pitch * 0.5;
  for (var i = 0; i < lines; i++) {
    final at = slot + (random.next() - 0.5) * pitch * 0.8;
    slot += pitch;
    if (at < rect.top || at > rect.bottom) continue;
    final strong = random.next() < 0.26;
    final alpha = strong ? 0.115 : 0.026 + random.next() * 0.038;
    final width = strong ? pitch * 0.41 : pitch * 0.18;
    final rise = pitch * (0.16 + random.next() * 0.44);
    final sign = random.next() < 0.5 ? -1.0 : 1.0;
    canvas.drawPath(
      Path()
        ..moveTo(rect.left - 4, at)
        ..cubicTo(
          rect.left + rect.width * 0.28,
          at + rise * sign,
          rect.left + rect.width * 0.46,
          at - rise * sign,
          rect.left + rect.width * 0.62,
          at + rise * 0.3 * sign,
        )
        ..cubicTo(
          rect.left + rect.width * 0.78,
          at + rise * sign,
          rect.left + rect.width * 0.9,
          at - rise * 0.6 * sign,
          rect.right + 4,
          at,
        ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width
        ..color = colors.chromeGrain.withValues(alpha: alpha),
    );
    if (!strong) continue;
    final pore = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width * 0.9
      ..color = colors.chromeGrain.withValues(alpha: 0.17);
    for (var q = 0; q < math.max(2, (rect.width / 42).round()); q++) {
      final x = rect.left + rect.width * random.next();
      final length = pitch * (0.8 + random.next() * 2.6);
      canvas.drawLine(
        Offset(x, at + (random.next() - 0.5) * width),
        Offset(x + length, at + (random.next() - 0.5) * width),
        pore,
      );
    }
  }
}

/// How the face under the grain is lit.
enum FaceMode {
  /// As it ships: a full corner-to-corner sweep, highlight to shade, whatever
  /// the surface's size.
  sweep,

  /// One colour. The rim and the contact shadow give the form.
  flat,

  /// A sweep whose strength falls off with the surface's size. A small key does
  /// catch light across its width; a panel five times as wide, under the same
  /// light, is very nearly uniform.
  sized,
}

/// One maple face with a given grain, drawn the way the app draws it: iron rim,
/// face gradient, then the grain clipped inside.
class _Sample extends StatelessWidget {
  const _Sample({
    required this.size,
    required this.grain,
    this.seed = 3,
    this.face = FaceMode.sweep,
  });

  final Size size;
  final void Function(Canvas, Rect, CourierColors, int) grain;
  final int seed;
  final FaceMode face;

  @override
  Widget build(BuildContext context) {
    return SizedBox.fromSize(
      size: size,
      child: CustomPaint(
        painter: _SamplePainter(
          colors: CourierColors.of(context),
          grain: grain,
          seed: seed,
          face: face,
        ),
      ),
    );
  }
}

class _SamplePainter extends CustomPainter {
  const _SamplePainter({
    required this.colors,
    required this.grain,
    required this.seed,
    required this.face,
  });

  final CourierColors colors;
  final void Function(Canvas, Rect, CourierColors, int) grain;
  final int seed;
  final FaceMode face;

  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromLTWH(0, 0, size.width, size.height - 4);
    const rim = 5.0;
    final outer = RRect.fromRectAndRadius(body, const Radius.circular(11));
    canvas
      ..drawRRect(
        outer.shift(const Offset(2, 4)),
        Paint()
          ..color = colors.chromeRimShadow.withValues(alpha: 0.34)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
      )
      ..drawRRect(
        outer,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const [0, 0.18, 0.72, 1],
            colors: [
              colors.chromeRimHighlight,
              colors.chromeRim,
              colors.chromeRim,
              colors.chromeRimShadow,
            ],
          ).createShader(body),
      )
      ..drawRRect(
        outer.deflate(1.05),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.1
          ..color = colors.outline,
      );

    final faceRect = body.deflate(rim);
    final faceShape = RRect.fromRectAndRadius(
      faceRect,
      const Radius.circular(6),
    );
    final lit = switch (face) {
      FaceMode.sweep => 1.0,
      FaceMode.flat => 0.0,
      FaceMode.sized => (1 - (faceRect.shortestSide - 40) / 260).clamp(
        0.12,
        1.0,
      ),
    };
    canvas
      ..drawRRect(
        faceShape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const [0, 0.38, 0.76, 1],
            colors: [
              Color.lerp(colors.chromeFace, colors.chromeFaceHighlight, lit)!,
              colors.chromeFace,
              colors.chromeFace,
              Color.lerp(colors.chromeFace, colors.chromeFaceShade, lit)!,
            ],
          ).createShader(faceRect),
      )
      ..save()
      ..clipRRect(faceShape);
    grain(canvas, faceRect, colors, seed);
    canvas
      ..restore()
      ..drawRRect(
        faceShape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = colors.outline.withValues(alpha: 0.72),
      );
  }

  @override
  bool shouldRepaint(_SamplePainter oldDelegate) => true;
}

/// One candidate paint job for a command key: the face, and the rim that goes
/// with it. The owner's note was that the rim has to move with the face -- an
/// orange key inside the iron rim is a maple key that has been recoloured.
class KeyTone {
  const KeyTone({
    required this.name,
    required this.faceHi,
    required this.face,
    required this.faceShade,
    required this.rimHi,
    required this.rim,
    required this.rimShade,
  });

  final String name;
  final Color faceHi;
  final Color face;
  final Color faceShade;
  final Color rimHi;
  final Color rim;
  final Color rimShade;
}

const keyTones = <KeyTone>[
  KeyTone(
    name: 'now  maple in iron',
    faceHi: Color(0xFFF8DEA4),
    face: Color(0xFFF0CB83),
    faceShade: Color(0xFFDDAA5E),
    rimHi: Color(0xFF918E80),
    rim: Color(0xFF45433C),
    rimShade: Color(0xFF181917),
  ),
  KeyTone(
    name: 'A  amber',
    faceHi: Color(0xFFFBD98A),
    face: Color(0xFFF5C044),
    faceShade: Color(0xFFD89A22),
    rimHi: Color(0xFFC08A2A),
    rim: Color(0xFF7A4E12),
    rimShade: Color(0xFF3E2606),
  ),
  KeyTone(
    name: 'B  orange',
    faceHi: Color(0xFFFBC77A),
    face: Color(0xFFF0A02F),
    faceShade: Color(0xFFD07A16),
    rimHi: Color(0xFFB9631A),
    rim: Color(0xFF7A3A0C),
    rimShade: Color(0xFF401C03),
  ),
  KeyTone(
    name: 'C  yellow',
    faceHi: Color(0xFFFDE79A),
    face: Color(0xFFF7D148),
    faceShade: Color(0xFFE0B024),
    rimHi: Color(0xFFC9A32B),
    rim: Color(0xFF806515),
    rimShade: Color(0xFF3F3106),
  ),
  KeyTone(
    name: "D  the parcel's orange",
    faceHi: Color(0xFFF3B172),
    face: Color(0xFFE08C3A),
    faceShade: Color(0xFFC2701F),
    rimHi: Color(0xFFAD6517),
    rim: Color(0xFF7A430D),
    rimShade: Color(0xFF3D2007),
  ),
  KeyTone(
    name: 'E  amber face, iron rim',
    faceHi: Color(0xFFFBD98A),
    face: Color(0xFFF5C044),
    faceShade: Color(0xFFD89A22),
    rimHi: Color(0xFF918E80),
    rim: Color(0xFF45433C),
    rimShade: Color(0xFF181917),
  ),
];

class _KeyPainter extends CustomPainter {
  const _KeyPainter({required this.tone, required this.colors, this.seed = 4});

  final KeyTone tone;
  final CourierColors colors;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromLTWH(0, 0, size.width, size.height - 3);
    final outer = RRect.fromRectAndRadius(body, const Radius.circular(10));
    canvas
      ..drawRRect(
        outer.shift(const Offset(2, 3)),
        Paint()
          ..color = tone.rimShade.withValues(alpha: 0.42)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
      )
      ..drawRRect(
        outer,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const [0, 0.18, 0.72, 1],
            colors: [tone.rimHi, tone.rim, tone.rim, tone.rimShade],
          ).createShader(body),
      )
      ..drawRRect(
        outer.deflate(0.63),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.26
          ..color = colors.outline,
      );

    final faceRect = body.deflate(3);
    final faceShape = RRect.fromRectAndRadius(
      faceRect,
      const Radius.circular(7),
    );
    final lit = (1 - (faceRect.shortestSide - 40) / 260).clamp(0.12, 1.0);
    canvas
      ..drawRRect(
        faceShape,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const [0, 0.38, 0.76, 1],
            colors: [
              Color.lerp(tone.face, tone.faceHi, lit)!,
              tone.face,
              tone.face,
              Color.lerp(tone.face, tone.faceShade, lit)!,
            ],
          ).createShader(faceRect),
      )
      ..save()
      ..clipRRect(faceShape);
    paintShippedGrain(canvas, faceRect, colors, seed);
    canvas
      ..restore()
      ..drawRRect(
        faceShape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.66
          ..color = colors.outline.withValues(alpha: 0.72),
      );
  }

  @override
  bool shouldRepaint(_KeyPainter oldDelegate) => true;
}

class _Key extends StatelessWidget {
  const _Key({
    required this.tone,
    required this.command,
    required this.label,
    required this.seed,
  });

  final KeyTone tone;
  final RobotCommand command;
  final String label;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    return SizedBox(
      width: 150,
      height: 51,
      child: CustomPaint(
        painter: _KeyPainter(tone: tone, colors: colors, seed: seed),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CommandGlyph(command: command, color: colors.textPrimary, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  testWidgets('wood grain matrix', (tester) async {
    tester.view.physicalSize = const Size(2780, 1110);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    const details = [0.25, 0.5, 0.75, 1.0];
    const contrasts = [0.25, 0.55, 0.9];

    Widget cell(String label, Widget panel, Widget key) => Padding(
      padding: const EdgeInsets.all(9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              // Named explicitly: without a family the test binding falls back
              // to its placeholder font and every label renders as boxes.
              fontFamily: 'Roboto',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF6B5236),
            ),
          ),
          const SizedBox(height: 4),
          Row(children: [panel, const SizedBox(width: 8), key]),
        ],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: Builder(
          builder: (context) => ColoredBox(
            color: CourierColors.of(context).background,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      cell(
                        'now  (ships today)',
                        const _Sample(
                          size: Size(300, 68),
                          grain: paintCurrentGrain,
                        ),
                        const _Sample(
                          size: Size(112, 52),
                          grain: paintCurrentGrain,
                        ),
                      ),
                    ],
                  ),
                  for (final d in details)
                    Row(
                      children: [
                        for (final c in contrasts)
                          cell(
                            'detail ${d.toStringAsFixed(2)}   '
                            'contrast ${c.toStringAsFixed(2)}',
                            _Sample(
                              size: const Size(300, 68),
                              grain: (canvas, r, colors, seed) => paintGrain(
                                canvas,
                                r,
                                colors,
                                GrainSpec(detail: d, contrast: c),
                                seed,
                              ),
                            ),
                            _Sample(
                              size: const Size(112, 52),
                              seed: 5,
                              grain: (canvas, r, colors, seed) => paintGrain(
                                canvas,
                                r,
                                colors,
                                GrainSpec(detail: d, contrast: c),
                                seed,
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('study/wood-matrix.png'),
    );
  });

  testWidgets('face lighting', (tester) async {
    tester.view.physicalSize = const Size(2400, 1000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    Widget column(String label, FaceMode mode) => Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF6B5236),
            ),
          ),
          const SizedBox(height: 6),
          _Sample(
            size: const Size(340, 330),
            grain: paintShippedGrain,
            face: mode,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _Sample(
                size: const Size(150, 52),
                grain: paintShippedGrain,
                seed: 5,
                face: mode,
              ),
              const SizedBox(width: 10),
              _Sample(
                size: const Size(52, 52),
                grain: paintShippedGrain,
                seed: 9,
                face: mode,
              ),
            ],
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: Builder(
          builder: (context) => ColoredBox(
            color: CourierColors.of(context).background,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                column('A  sweep (ships today)', FaceMode.sweep),
                column('B  flat', FaceMode.flat),
                column('C  sweep scaled by size', FaceMode.sized),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('study/face-lighting.png'),
    );
  });

  testWidgets('command key tones', (tester) async {
    tester.view.physicalSize = const Size(1200, 1560);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: Builder(
          builder: (context) {
            final colors = CourierColors.of(context);
            return ColoredBox(
              color: colors.background,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final tone in keyTones) ...[
                      Text(
                        tone.name,
                        style: const TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF6B5236),
                        ),
                      ),
                      const SizedBox(height: 5),
                      // On the console's own wood, because that is what they
                      // sit on and a key judged against the page is judged
                      // against the wrong thing.
                      SizedBox(
                        width: 560,
                        child: CourierMaterialSurface(
                          radius: 16,
                          rimWidth: 5,
                          quiet: true,
                          shadowDepth: 4,
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _Key(
                                tone: tone,
                                command: RobotCommand.forward,
                                label: 'Forward',
                                seed: 4,
                              ),
                              const SizedBox(width: 10),
                              _Key(
                                tone: tone,
                                command: RobotCommand.right,
                                label: 'Right',
                                seed: 8,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('study/key-tones.png'),
    );
  });

  testWidgets('command key hover', (tester) async {
    tester.view.physicalSize = const Size(1240, 1540);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    const face = Color(0xFFF0A02F);
    const shade = Color(0xFFD07A16);

    // What Material puts over a hovered InkWell in a light theme, and the
    // reason the key goes dirty: a black wash on orange is orange with soot on
    // it, not a lit orange.
    const overlays = <(String, Color)>[
      ('now  black 4%', Color(0x0A000000)),
      ('lighter  white 10%', Color(0x1AFFFFFF)),
      ('lighter  white 20%', Color(0x33FFFFFF)),
      ('darker  black 8%', Color(0x14000000)),
      ('darker  black 15%', Color(0x26000000)),
      ('intense  own shade 30%', Color(0x4DD07A16)),
      ('intense  hot orange 30%', Color(0x4DFF8A00)),
      ('hue  toward yellow 30%', Color(0x4DFFC400)),
      ('hue  toward red 30%', Color(0x4DE5551B)),
    ];

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: Builder(
          builder: (context) {
            final colors = CourierColors.of(context);
            return ColoredBox(
              color: Color.alphaBlend(
                CourierQuietPanel.wash,
                colors.chromeFace,
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'resting key on the left of each pair, hovered on the right',
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF6B5236),
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final entry in overlays) ...[
                      Text(
                        entry.$1,
                        style: const TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF6B5236),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const _Key(
                            tone: KeyTone(
                              name: '',
                              faceHi: Color(0xFFFBC77A),
                              face: face,
                              faceShade: shade,
                              rimHi: Color(0xFFB9631A),
                              rim: Color(0xFF7A3A0C),
                              rimShade: Color(0xFF401C03),
                            ),
                            command: RobotCommand.forward,
                            label: 'Forward',
                            seed: 4,
                          ),
                          const SizedBox(width: 12),
                          Stack(
                            children: [
                              const _Key(
                                tone: KeyTone(
                                  name: '',
                                  faceHi: Color(0xFFFBC77A),
                                  face: face,
                                  faceShade: shade,
                                  rimHi: Color(0xFFB9631A),
                                  rim: Color(0xFF7A3A0C),
                                  rimShade: Color(0xFF401C03),
                                ),
                                command: RobotCommand.forward,
                                label: 'Forward',
                                seed: 4,
                              ),
                              // The overlay lands on the face, inside the rim,
                              // which is where an ink response paints it.
                              Positioned.fill(
                                left: 3,
                                top: 3,
                                right: 3,
                                bottom: 6,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: entry.$2,
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('study/key-hover.png'),
    );
  });

  testWidgets('command key hover, rim', (tester) async {
    tester.view.physicalSize = const Size(1240, 700);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    // The shipped key.
    const rest = KeyTone(
      name: '',
      faceHi: Color(0xFFFBC77A),
      face: Color(0xFFF0A02F),
      faceShade: Color(0xFFD07A16),
      rimHi: Color(0xFFB9631A),
      rim: Color(0xFF7A3A0C),
      rimShade: Color(0xFF401C03),
    );

    // The same ramp, shifted one step up, so the rim is lit rather than
    // repainted: what was the highlight becomes the body, and a brighter amber
    // takes the highlight.
    const lifted = KeyTone(
      name: '',
      faceHi: Color(0xFFFBC77A),
      face: Color(0xFFF0A02F),
      faceShade: Color(0xFFD07A16),
      rimHi: Color(0xFFE08A2E),
      rim: Color(0xFFB9631A),
      rimShade: Color(0xFF7A3A0C),
    );

    const wash = Color(0x4DFF8A00);

    Widget pair(String label, KeyTone hoverTone, Color? overlay) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Roboto',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF6B5236),
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              const _Key(
                tone: rest,
                command: RobotCommand.forward,
                label: 'Forward',
                seed: 4,
              ),
              const SizedBox(width: 14),
              Stack(
                children: [
                  _Key(
                    tone: hoverTone,
                    command: RobotCommand.forward,
                    label: 'Forward',
                    seed: 4,
                  ),
                  if (overlay != null)
                    Positioned.fill(
                      left: 3,
                      top: 3,
                      right: 3,
                      bottom: 6,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: overlay,
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: Builder(
          builder: (context) {
            final colors = CourierColors.of(context);
            return ColoredBox(
              color: Color.alphaBlend(
                CourierQuietPanel.wash,
                colors.chromeFace,
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'resting on the left, hovered on the right',
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF6B5236),
                      ),
                    ),
                    const SizedBox(height: 12),
                    pair('A  face only  (ships now)', rest, wash),
                    pair('B  rim only', lifted, null),
                    pair('C  rim and face', lifted, wash),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('study/key-hover-rim.png'),
    );
  });

  testWidgets('blue key gradients', (tester) async {
    tester.view.physicalSize = const Size(660, 1700);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    const accent = Color(0xFF356CB6);
    const accentShadow = Color(0xFF234A82);
    const onAccent = Color(0xFFFFF8E7);
    Color white(double t) => Color.lerp(accent, Colors.white, t)!;
    Color dark(double t) => Color.lerp(accent, accentShadow, t)!;

    // Each entry is the shader for the face, and whether a bright hairline is
    // drawn just inside the top edge.
    final styles = <(String, Gradient, bool)>[
      (
        'A  now: diagonal, half strength',
        LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, 0.38, 0.76, 1],
          colors: [white(0.13), accent, accent, dark(0.46)],
        ),
        false,
      ),
      ('B  flat', const LinearGradient(colors: [accent, accent]), false),
      (
        'C  vertical, soft',
        LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [white(0.18), dark(0.55)],
        ),
        false,
      ),
      (
        'D  vertical, gentle',
        LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.55, 1],
          colors: [white(0.12), accent, dark(0.4)],
        ),
        false,
      ),
      (
        'E  glass: bright half, hard midline',
        LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.5, 0.5, 1],
          colors: [white(0.34), white(0.1), accent, dark(0.3)],
        ),
        false,
      ),
      (
        'F  top sheen only, flat below',
        LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.34, 1],
          colors: [white(0.26), accent, accent],
        ),
        false,
      ),
      (
        'G  diagonal, full strength',
        LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0, 0.38, 0.76, 1],
          colors: [white(0.28), accent, accent, accentShadow],
        ),
        false,
      ),
      (
        'H  lit from below',
        LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [dark(0.45), white(0.14)],
        ),
        false,
      ),
      (
        'I  vertical gentle, with a top light line',
        LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.55, 1],
          colors: [white(0.12), accent, dark(0.4)],
        ),
        true,
      ),
      (
        'J  flat, with a top light line',
        const LinearGradient(colors: [accent, accent]),
        true,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: Builder(
          builder: (context) {
            final colors = CourierColors.of(context);
            return ColoredBox(
              color: Color.alphaBlend(
                CourierQuietPanel.wash,
                colors.chromeFace,
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final style in styles) ...[
                      Text(
                        style.$1,
                        style: const TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF6B5236),
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: 260,
                        height: 51,
                        child: CustomPaint(
                          painter: _BluePainter(
                            colors: colors,
                            face: style.$2,
                            topLine: style.$3,
                          ),
                          child: const Center(
                            child: Text(
                              'Run',
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: onAccent,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('study/blue-gradients.png'),
    );
  });
}

class _BluePainter extends CustomPainter {
  const _BluePainter({
    required this.colors,
    required this.face,
    required this.topLine,
  });

  final CourierColors colors;
  final Gradient face;
  final bool topLine;

  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromLTWH(0, 0, size.width, size.height - 3);
    final outer = RRect.fromRectAndRadius(body, const Radius.circular(10));
    canvas
      ..drawRRect(
        outer.shift(const Offset(2, 3)),
        Paint()
          ..color = colors.chromeRimShadow.withValues(alpha: 0.34)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2),
      )
      ..drawRRect(
        outer,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const [0, 0.18, 0.72, 1],
            colors: [
              colors.chromeRimHighlight,
              colors.chromeRim,
              colors.chromeRim,
              colors.chromeRimShadow,
            ],
          ).createShader(body),
      )
      ..drawRRect(
        outer.deflate(0.63),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.26
          ..color = colors.outline,
      );

    final faceRect = body.deflate(3);
    final shape = RRect.fromRectAndRadius(faceRect, const Radius.circular(7));
    canvas.drawRRect(shape, Paint()..shader = face.createShader(faceRect));
    if (topLine) {
      canvas
        ..save()
        ..clipRRect(shape)
        ..drawLine(
          Offset(faceRect.left + 6, faceRect.top + 1.4),
          Offset(faceRect.right - 6, faceRect.top + 1.4),
          Paint()
            ..strokeWidth = 1.6
            ..strokeCap = StrokeCap.round
            ..color = Colors.white.withValues(alpha: 0.34),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_BluePainter oldDelegate) => true;
}
