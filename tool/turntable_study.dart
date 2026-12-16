// Variants for the turntable's mark, drawn at the size a phone actually shows.
//
//   flutter test --update-goldens tool/turntable_study.dart
//
// The question this answers: which way does this plate turn? The shipped mark
// is a 180-degree horseshoe whose two ends are both at the bottom, so telling
// the head from the tail is a matter of squinting -- and the arc promises a
// half turn where the cell does a quarter.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _plate = Color(0xFF8E8574);
const _plateDark = Color(0xFF6E6657);
const _edge = Color(0xFF2C2318);
const _mark = Color(0xFFEDE7DA);
const _markInk = Color(0xFF3A2E20);
const _floor = Color(0xFFF8D38D);

/// Each variant draws a plate that turns the robot RIGHT, arriving from the
/// south (driving north) and leaving east. Every one is drawn at three sizes.
typedef Variant = (String name, void Function(Canvas, double c) draw);

void _plateUnder(Canvas canvas, double c) {
  final r = Rect.fromLTWH(0, 0, c, c).deflate(c * 0.045);
  final rr = RRect.fromRectAndRadius(r, Radius.circular(c * 0.13));
  canvas
    ..drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_plate, _plateDark],
        ).createShader(r),
    )
    ..drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, c * 0.035)
        ..color = _edge,
    );
}

/// A stroked path with a dark keyline under it, which is how every other mark
/// on this board survives a busy floor.
void _inked(Canvas canvas, Path path, double width) {
  canvas
    ..drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * 1.85
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = _markInk,
    )
    ..drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = _mark,
    );
}

void _head(Canvas canvas, Offset tip, Offset along, double size) {
  final across = Offset(-along.dy, along.dx);
  final path = Path()
    ..moveTo(tip.dx + along.dx * size, tip.dy + along.dy * size)
    ..lineTo(
      tip.dx - along.dx * size * 0.35 + across.dx * size * 0.78,
      tip.dy - along.dy * size * 0.35 + across.dy * size * 0.78,
    )
    ..lineTo(
      tip.dx - along.dx * size * 0.35 - across.dx * size * 0.78,
      tip.dy - along.dy * size * 0.35 - across.dy * size * 0.78,
    )
    ..close();
  canvas
    ..drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * 0.55
        ..strokeJoin = StrokeJoin.round
        ..color = _markInk,
    )
    ..drawPath(path, Paint()..color = _mark);
}

/// A: the shipped mark, for comparison. Half-turn arc, both ends at the bottom.
void _shipped(Canvas canvas, double c) {
  final centre = Offset(c / 2, c * 0.54);
  final radius = c * 0.26;
  final rect = Rect.fromCircle(center: centre, radius: radius);
  _inked(canvas, Path()..addArc(rect, math.pi, math.pi), c * 0.1);
  _head(
    canvas,
    Offset(centre.dx + radius, centre.dy),
    const Offset(0, 1),
    c * 0.1,
  );
}

/// B: a quarter arc only -- the angle the cell actually turns.
void _quarter(Canvas canvas, double c) {
  final centre = Offset(c * 0.34, c * 0.66);
  final radius = c * 0.32;
  final rect = Rect.fromCircle(center: centre, radius: radius);
  _inked(canvas, Path()..addArc(rect, -math.pi / 2, math.pi / 2), c * 0.1);
  _head(
    canvas,
    Offset(centre.dx + radius, centre.dy),
    const Offset(0, 1),
    c * 0.105,
  );
}

/// C: in and out. A straight stem from the edge the robot arrives at, a bend,
/// and an arrow leaving the edge it departs by -- the route, not the rotation.
void _elbow(Canvas canvas, double c) {
  final path = Path()
    ..moveTo(c * 0.5, c * 0.86)
    ..lineTo(c * 0.5, c * 0.52)
    ..quadraticBezierTo(c * 0.5, c * 0.4, c * 0.62, c * 0.4)
    ..lineTo(c * 0.74, c * 0.4);
  _inked(canvas, path, c * 0.1);
  _head(canvas, Offset(c * 0.76, c * 0.4), const Offset(1, 0), c * 0.105);
}

/// D: the elbow, with the entry end squared off so the two ends can never be
/// confused for one another even when the head is small.
void _elbowFoot(Canvas canvas, double c) {
  final path = Path()
    ..moveTo(c * 0.5, c * 0.84)
    ..lineTo(c * 0.5, c * 0.5)
    ..quadraticBezierTo(c * 0.5, c * 0.38, c * 0.62, c * 0.38)
    ..lineTo(c * 0.72, c * 0.38);
  _inked(canvas, path, c * 0.1);
  _head(canvas, Offset(c * 0.75, c * 0.38), const Offset(1, 0), c * 0.105);
  // A bar across the tail: this is where you come in.
  _inked(
    canvas,
    Path()
      ..moveTo(c * 0.38, c * 0.86)
      ..lineTo(c * 0.62, c * 0.86),
    c * 0.075,
  );
}

/// E: a quarter arc with a pivot dot, so the plate reads as turning about its
/// own centre rather than as a piece of pipe.
void _pivot(Canvas canvas, double c) {
  final centre = Offset(c * 0.5, c * 0.5);
  final radius = c * 0.28;
  final rect = Rect.fromCircle(center: centre, radius: radius);
  _inked(canvas, Path()..addArc(rect, math.pi * 0.75, math.pi / 2), c * 0.095);
  final tip =
      centre +
      Offset(math.cos(math.pi * 1.25), math.sin(math.pi * 1.25)) * radius;
  _head(canvas, tip, const Offset(1, -1) / math.sqrt2, c * 0.1);
  canvas.drawCircle(centre, c * 0.055, Paint()..color = _markInk);
  canvas.drawCircle(centre, c * 0.033, Paint()..color = _mark);
}

/// F: two chevrons around a corner, borrowing the belt's own vocabulary but
/// bent -- a belt that turns you rather than carries you.
void _chevrons(Canvas canvas, double c) {
  void chev(Offset at, Offset dir) {
    final across = Offset(-dir.dy, dir.dx);
    final s = c * 0.15;
    _inked(
      canvas,
      Path()
        ..moveTo(
          at.dx - dir.dx * s * 0.5 + across.dx * s,
          at.dy - dir.dy * s * 0.5 + across.dy * s,
        )
        ..lineTo(at.dx + dir.dx * s * 0.6, at.dy + dir.dy * s * 0.6)
        ..lineTo(
          at.dx - dir.dx * s * 0.5 - across.dx * s,
          at.dy - dir.dy * s * 0.5 - across.dy * s,
        ),
      c * 0.09,
    );
  }

  chev(Offset(c * 0.44, c * 0.66), const Offset(0, -1));
  chev(Offset(c * 0.66, c * 0.44), const Offset(1, 0));
}

/// G: the corner itself. A right angle with the outgoing arm arrowed, drawn
/// heavy so it survives at 29dp -- closest to a road sign.
void _sign(Canvas canvas, double c) {
  final path = Path()
    ..moveTo(c * 0.44, c * 0.82)
    ..lineTo(c * 0.44, c * 0.44)
    ..lineTo(c * 0.68, c * 0.44);
  _inked(canvas, path, c * 0.13);
  _head(canvas, Offset(c * 0.72, c * 0.44), const Offset(1, 0), c * 0.13);
}

/// H: the corner sign's weight, but as a pure quarter arc -- no straight arms,
/// so it says "a quarter turn, this way round" without implying which edge the
/// robot arrives at. The plate turns relative to whatever drives on, and an
/// elbow silently promises one particular entry.
void _heavyArc(Canvas canvas, double c) {
  final centre = Offset(c * 0.38, c * 0.62);
  final radius = c * 0.30;
  final rect = Rect.fromCircle(center: centre, radius: radius);
  _inked(canvas, Path()..addArc(rect, -math.pi / 2, math.pi / 2), c * 0.135);
  _head(
    canvas,
    Offset(centre.dx + radius, centre.dy),
    const Offset(0, 1),
    c * 0.145,
  );
}

/// I: the same idea swung to the middle of the plate and opened out, so the
/// arc reads at a glance as a rotation of the plate itself.
void _wheelArc(Canvas canvas, double c) {
  final centre = Offset(c * 0.5, c * 0.5);
  final radius = c * 0.27;
  final rect = Rect.fromCircle(center: centre, radius: radius);
  _inked(canvas, Path()..addArc(rect, math.pi * 0.9, math.pi * 0.72), c * 0.13);
  final end = math.pi * 1.62;
  final tip = centre + Offset(math.cos(end), math.sin(end)) * radius;
  _head(canvas, tip, Offset(-math.sin(end), math.cos(end)), c * 0.14);
}

const _variants = <Variant>[
  ('A shipped (half turn)', _shipped),
  ('B quarter arc', _quarter),
  ('C elbow: in and out', _elbow),
  ('D elbow + entry bar', _elbowFoot),
  ('E arc on a pivot', _pivot),
  ('F bent chevrons', _chevrons),
  ('G corner sign', _sign),
  ('H heavy quarter arc', _heavyArc),
  ('I arc across the plate', _wheelArc),
];

// 29 is the smallest cell the project tests (a 10-wide board on a 360dp phone);
// 46 is a 5-wide board on the same phone; 92 is that board on a desktop tab.
const _sizes = <double>[29, 46, 92];

class _Sheet extends StatelessWidget {
  const _Sheet();

  @override
  Widget build(BuildContext context) {
    // No labels: a golden test renders text with a placeholder font, so a
    // caption here is a row of black boxes. The order is A to G, top to
    // bottom, and it is written down beside the sheet instead.
    return ColoredBox(
      color: _floor,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final variant in _variants)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    for (final size in _sizes)
                      Padding(
                        padding: const EdgeInsets.only(right: 18),
                        child: SizedBox(
                          width: size,
                          height: size,
                          child: CustomPaint(
                            painter: _VariantPainter(variant.$2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _VariantPainter extends CustomPainter {
  const _VariantPainter(this.draw);

  final void Function(Canvas, double) draw;

  @override
  void paint(Canvas canvas, Size size) {
    _plateUnder(canvas, size.width);
    draw(canvas, size.width);
  }

  @override
  bool shouldRepaint(_VariantPainter oldDelegate) => true;
}

void main() {
  testWidgets('turntable marks', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Center(child: RepaintBoundary(child: _Sheet())),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(_Sheet),
      matchesGoldenFile('study/turntable-marks.png'),
    );
  });
}
