import 'dart:ui' as ui;

import 'package:courier_bot/game/application/game_session.dart';
import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:courier_bot/game/presentation/board_painter.dart';
import 'package:courier_bot/game/presentation/board_sprites.dart';
import 'package:courier_bot/theme/courier_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The disc turns the same way as the robot the plate turns.
///
/// A plate turns what drives onto it a quarter left or right (D-059), and the
/// arrow cut into its disc is the only thing on the board that says which. The
/// disc changes quarter once, under the robot, and is seen again when the robot
/// drives off -- so what the player compares is the mark before and the mark
/// after. If it moved clockwise while the robot turned anticlockwise, the plate
/// shows the opposite of the rule it is there to teach.
///
/// That shipped: the session counts a left turn as three clockwise quarters,
/// and the painter applied the sense again on top, so every left disc turned
/// right. A right disc was correct, which is why one sense was not enough to
/// test. The quarter maths looked right in isolation; only the pixels were
/// wrong. So this paints a disc whose only feature is one mark at its top, and
/// reads back where the mark landed.
const _plate = GridPosition(1, 1);
const _markColor = Color(0xFFFF00FF);

LevelDefinition _level(TurnSense sense) => LevelDefinition(
  schemaVersion: 5,
  id: 'turntable-direction-${sense.name}',
  packId: 'test',
  title: 'Turntable direction',
  instruction: 'Test.',
  width: 3,
  height: 3,
  // One cell below the plate, driving up onto it.
  robotStart: const GridPosition(1, 2),
  robotDirection: Direction.north,
  parcelPosition: const GridPosition(0, 0),
  dockPosition: const GridPosition(2, 0),
  walls: const {},
  turntables: {_plate: sense},
  allowedCommands: const {RobotCommand.forward, RobotCommand.action},
  instructionLimit: 4,
  procedureSlots: 0,
  parCommands: 1,
);

/// The turntable atlas as the painter reads it: one row of base, left disc,
/// right disc. Each disc is blank except for one dot at twelve o'clock, so
/// whichever way the painter turns it, the dot says so.
Future<ui.Image> _markedAtlas() async {
  const cell = 512.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  for (final sprite in [
    BoardTurntableSprite.left,
    BoardTurntableSprite.right,
  ]) {
    canvas.drawCircle(
      Offset(sprite.index * cell + cell / 2, cell / 2 - 170),
      36,
      Paint()..color = _markColor,
    );
  }
  return recorder.endRecording().toImage(1536, 512);
}

/// Which way the dot points from the plate's centre, on the painted board.
Future<Direction> _markOn(BoardFrame frame, BoardSprites sprites) async {
  const size = Size(300, 300);
  final recorder = ui.PictureRecorder();
  BoardPainter(
    frame: frame,
    palette: CourierColors.standard.board,
    sprites: sprites,
  ).paint(Canvas(recorder), size);
  final image = await recorder.endRecording().toImage(300, 300);
  final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;

  final plate = frame.level.turntables.keys.single;
  final rect = BoardGeometry.fit(size, frame.level).cellRect(plate.x, plate.y);
  var count = 0;
  var sumX = 0.0;
  var sumY = 0.0;
  for (var y = rect.top.floor(); y < rect.bottom.ceil(); y++) {
    for (var x = rect.left.floor(); x < rect.right.ceil(); x++) {
      final i = (y * image.width + x) * 4;
      final r = bytes.getUint8(i);
      final g = bytes.getUint8(i + 1);
      final b = bytes.getUint8(i + 2);
      if (r > 200 && g < 80 && b > 200) {
        count++;
        sumX += x + 0.5;
        sumY += y + 0.5;
      }
    }
  }
  expect(count, greaterThan(20), reason: 'the mark was not painted');
  final dx = sumX / count - rect.center.dx;
  final dy = sumY / count - rect.center.dy;
  expect(
    Offset(dx, dy).distance,
    greaterThan(rect.width * 0.2),
    reason: 'the mark should sit well off the centre of the disc',
  );
  if (dx.abs() > dy.abs()) {
    return dx > 0 ? Direction.east : Direction.west;
  }
  return dy > 0 ? Direction.south : Direction.north;
}

void main() {
  for (final sense in TurnSense.values) {
    for (final turned in [false, true]) {
      final board = turned ? 'a board turned for display' : 'the board';
      testWidgets(
        'a ${sense.name} plate turns its disc the way it turns the robot, '
        'on $board',
        (tester) async {
          await tester.runAsync(() async {
            final sprites = BoardSprites.forTest({
              'assets/art/props/turntable-atlas.png': await _markedAtlas(),
            });
            final session = GameSession(level: _level(sense));
            addTearDown(session.dispose);
            session.addCommand(ProgramSection.main, RobotCommand.forward);

            // The robot is parked in a corner for the picture, so that the disc
            // is not under it. Where it is does not decide the disc; the quarter
            // turns from the session's replay history do.
            BoardFrame frame({double? plateSpin}) {
              final authored = BoardFrame(
                level: session.level,
                pose: const RobotPose(x: 2, y: 2, angle: 0, carrying: false),
                parcelPosition: session.level.parcelPosition,
                delivered: false,
                trail: const [],
                spinningPlate: plateSpin == null ? null : _plate,
                plateSpin: plateSpin ?? 0,
                turntableQuarterTurns: session.turntableQuarterTurns,
              );
              return turned ? authored.turnedClockwise() : authored;
            }

            // As drawn, before anything has driven on: twelve o'clock, or three
            // o'clock once the whole board is turned a quarter clockwise.
            final headingBefore = session.visibleState.direction;
            final before = await _markOn(frame(), sprites);
            expect(before, turned ? Direction.east : Direction.north);

            // Drive on. The plate turns the robot where it stands.
            session.stepForward();
            expect(session.visibleState.position, _plate);
            final headingAfter = session.visibleState.direction;
            expect(headingAfter, sense.applyTo(headingBefore));

            final after = await _markOn(frame(), sprites);
            expect(
              after,
              sense.applyTo(before),
              reason:
                  'the robot turned ${sense.name}, from $headingBefore to '
                  '$headingAfter, so the mark must go from $before one quarter '
                  '${sense.name} as well',
            );
            // Said once more without the helper, so a mistake shared by the
            // test and the rule cannot cancel out.
            expect(after, switch ((sense, turned)) {
              (TurnSense.left, false) => Direction.west,
              (TurnSense.right, false) => Direction.east,
              (TurnSense.left, true) => Direction.north,
              (TurnSense.right, true) => Direction.south,
            });

            // Mid-turn it swaps once, halfway, and never shows a third quarter.
            expect(await _markOn(frame(plateSpin: 0.25), sprites), before);
            expect(await _markOn(frame(plateSpin: 0.75), sprites), after);
          });
        },
      );
    }
  }
}
