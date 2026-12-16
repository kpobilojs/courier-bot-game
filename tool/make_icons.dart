// Renders the application icons.
//
//   flutter test --update-goldens tool/make_icons.dart
//
// The icon is the robot the board draws, from the same sheet the game loads
// and with the same crossbars on his treads, turned to face the player.
//
// It used to be a simplification built from rounded rectangles, on the
// argument that at 16px the art would be mush. That argument was written on
// 2026-09-01, three days before D-030 made the board illustrated -- when the
// project shipped no images at all, so nothing could be measured. Measured on
// 2026-09-28, at 16px the sprite keeps what an icon needs: dark treads, a blue
// chassis, two eyes and the red bumper. The mark it replaces was no crisper at
// that size, and it was the last primitive left in a game that is drawn.
//
// Note what the sheet does *not* carry: the crossbars. D-030 keeps anything
// that moves in the painter, and the treads turn as the robot drives, so the
// sheet has bare rubber where they run. An icon composed from the sheet alone
// is a robot with blank tracks -- which is exactly what the first attempt at
// this produced. It calls BoardPainter.paintTreadBars for them, at rest.
import 'dart:math' as math;

import 'package:courier_bot/game/presentation/board_painter.dart';
import 'package:courier_bot/game/presentation/board_sprites.dart';
import 'package:courier_bot/theme/courier_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class RobotIcon extends CustomPainter {
  const RobotIcon({required this.sprites, required this.padding});

  final BoardSprites sprites;

  /// Fraction of the side left empty around the robot. A maskable icon needs
  /// the safe area; a plain one can fill more of the square.
  final double padding;

  @override
  void paint(Canvas canvas, Size size) {
    const colors = CourierColors.standard;
    final palette = colors.board;
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.surfaceMuted);

    final side = math.min(size.width, size.height);
    final room = side * (1 - padding * 2);

    // The board's own proportions: the chassis is 0.82 of a cell across and
    // the treads stand wider than it, so the robot fills about 0.86 of one.
    // Sizing the cell from the room rather than the other way round is what
    // keeps the icon the same machine at every size.
    final cell = room / 0.86;

    final sprite = sprites.robot(physicalWidth: cell * 0.82);
    if (sprite == null) {
      throw StateError('the robot sheet did not load');
    }
    final width = cell * 0.82;
    final target = Rect.fromCenter(
      center: Offset.zero,
      width: width,
      height: width * sprite.source.height / sprite.source.width,
    );

    // The sheet draws him facing north, because that is the facing the board
    // rotates from. An icon has no heading to express and a face to show, so
    // he is turned to look out of it: eyes low, bumper below them, as a player
    // sees him driving south.
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..rotate(math.pi)
      ..drawImageRect(
        sprite.image,
        sprite.source,
        target,
        Paint()..filterQuality = FilterQuality.medium,
      );
    for (final treadSide in <double>[-1, 1]) {
      BoardPainter.paintTreadBars(canvas, cell, treadSide, 0, palette);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(RobotIcon oldDelegate) =>
      oldDelegate.padding != padding || oldDelegate.sprites != sprites;
}

void main() {
  late BoardSprites sprites;
  setUpAll(() async {
    sprites = await BoardSprites.load();
  });

  Future<void> icon(
    WidgetTester tester,
    String name,
    int side, {
    double padding = 0.06,
  }) async {
    tester.view.physicalSize = Size(side.toDouble(), side.toDouble());
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Center(
        child: SizedBox.square(
          dimension: side.toDouble(),
          child: CustomPaint(
            painter: RobotIcon(sprites: sprites, padding: padding),
          ),
        ),
      ),
    );
    await expectLater(
      find.byType(CustomPaint).first,
      matchesGoldenFile('../web/icons/$name.png'),
    );
  }

  testWidgets('extension and browser icons', (tester) async {
    for (final side in [16, 32, 48, 128, 192, 512]) {
      await icon(tester, 'icon-$side', side);
    }
    // A maskable icon is cropped to a circle by the platform, so the robot has
    // to sit inside the safe area rather than filling the square.
    await icon(tester, 'icon-maskable-512', 512, padding: 0.18);
  });
}
