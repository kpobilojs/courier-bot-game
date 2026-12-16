import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../game/domain/command.dart';

/// Draws a command icon with vector geometry instead of a text glyph.
///
/// The previous implementation relied on characters such as `↶` and `↷`, which
/// are absent from Roboto and render as missing-glyph boxes on Android. Every
/// command also needs a silhouette that is distinguishable without colour, so
/// the shapes are deliberately different from each other.
class CommandGlyph extends StatelessWidget {
  const CommandGlyph({
    required this.command,
    required this.color,
    this.size = 20,
    super.key,
  });

  final RobotCommand command;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: CommandGlyphPainter(command: command, color: color),
      ),
    );
  }
}

class CommandGlyphPainter extends CustomPainter {
  const CommandGlyphPainter({required this.command, required this.color});

  final RobotCommand command;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = math.min(size.width, size.height);
    canvas.save();
    canvas.translate(
      (size.width - unit) / 2 + unit / 2,
      (size.height - unit) / 2 + unit / 2,
    );
    switch (command) {
      case RobotCommand.forward:
        _paintForward(canvas, unit);
      case RobotCommand.left:
        _paintTurn(canvas, unit, clockwise: false);
      case RobotCommand.right:
        _paintTurn(canvas, unit, clockwise: true);
      case RobotCommand.action:
        _paintAction(canvas, unit);
      case RobotCommand.procedure1:
        _paintProcedure(canvas, unit);
    }
    canvas.restore();
  }

  /// A straight arrow pointing up: movement along the facing direction.
  void _paintForward(Canvas canvas, double unit) {
    final stroke = unit * 0.14;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final top = -unit * 0.36;
    final bottom = unit * 0.36;
    canvas
      ..drawLine(Offset(0, bottom), Offset(0, top), paint)
      ..drawPath(
        Path()
          ..moveTo(-unit * 0.22, top + unit * 0.22)
          ..lineTo(0, top)
          ..lineTo(unit * 0.22, top + unit * 0.22),
        paint,
      );
  }

  /// An elbow arrow: up the shaft, a square corner, and a head pointing the
  /// way the robot ends up facing.
  ///
  /// It replaces a three-quarter rotation arc. The arc was a symbol for "turn"
  /// and had to be learned; an elbow is a picture of the move, and it shares
  /// its shaft and head with [_paintForward], so the three commands read as
  /// one set rather than as two arrows and a logo.
  void _paintTurn(Canvas canvas, double unit, {required bool clockwise}) {
    final stroke = unit * 0.14;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.save();
    // Authored as the right turn and mirrored for the left, so the two are
    // exactly each other's reflection and cannot drift apart.
    if (!clockwise) {
      canvas.scale(-1, 1);
    }
    final shaftX = -unit * 0.20;
    final cornerY = -unit * 0.16;
    final tipX = unit * 0.22;
    canvas
      ..drawPath(
        Path()
          ..moveTo(shaftX, unit * 0.34)
          ..lineTo(shaftX, cornerY)
          ..lineTo(tipX, cornerY),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(tipX - unit * 0.18, cornerY - unit * 0.15)
          ..lineTo(tipX, cornerY)
          ..lineTo(tipX - unit * 0.18, cornerY + unit * 0.15),
        paint,
      );
    canvas.restore();
  }

  /// A parcel with a two-headed vertical arrow: load or unload here.
  void _paintAction(Canvas canvas, double unit) {
    final stroke = unit * 0.12;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final box = RRect.fromRectAndRadius(
      Rect.fromLTRB(-unit * 0.34, unit * 0.02, unit * 0.34, unit * 0.38),
      Radius.circular(unit * 0.07),
    );
    canvas
      ..drawRRect(box, line)
      ..drawLine(Offset(0, unit * 0.02), Offset(0, unit * 0.38), line)
      ..drawLine(Offset(0, -unit * 0.42), Offset(0, -unit * 0.12), line)
      ..drawPath(
        Path()
          ..moveTo(-unit * 0.16, -unit * 0.26)
          ..lineTo(0, -unit * 0.42)
          ..lineTo(unit * 0.16, -unit * 0.26),
        line,
      );
  }

  /// A bracketed slot holding a hand-drawn "1": the call marker.
  ///
  /// The numeral is strokes, not text. Every other glyph here exists because
  /// the text symbols this file replaced had no glyph in Roboto, and a
  /// [TextPainter] would quietly reintroduce that dependency.
  void _paintProcedure(Canvas canvas, double unit) {
    final stroke = unit * 0.11;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final left = -unit * 0.42;
    final right = unit * 0.42;
    final top = -unit * 0.36;
    final bottom = unit * 0.36;
    final inset = unit * 0.16;
    canvas
      ..drawPath(
        Path()
          ..moveTo(left + inset, top)
          ..lineTo(left, top)
          ..lineTo(left, bottom)
          ..lineTo(left + inset, bottom),
        line,
      )
      ..drawPath(
        Path()
          ..moveTo(right - inset, top)
          ..lineTo(right, top)
          ..lineTo(right, bottom)
          ..lineTo(right - inset, bottom),
        line,
      )
      ..drawPath(
        Path()
          ..moveTo(-unit * 0.1, -unit * 0.12)
          ..lineTo(unit * 0.02, -unit * 0.22)
          ..lineTo(unit * 0.02, unit * 0.22)
          ..moveTo(-unit * 0.08, unit * 0.22)
          ..lineTo(unit * 0.12, unit * 0.22),
        line,
      );
  }

  @override
  bool shouldRepaint(CommandGlyphPainter oldDelegate) {
    return oldDelegate.command != command || oldDelegate.color != color;
  }
}
