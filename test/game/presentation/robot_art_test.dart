import 'dart:math' show pi;

import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/presentation/board_painter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('carried parcel sits on the rear cargo deck', () {
    expect(BoardPainter.carriedParcelOffset(100).dx, 0);
    expect(BoardPainter.carriedParcelOffset(100).dy, 17);
  });

  test('cargo deck rotates with every other robot detail', () {
    expect(BoardPainter.carriedParcelWorldOffset(100, 0), const Offset(0, 17));
    final east = BoardPainter.carriedParcelWorldOffset(100, pi / 2);
    expect(east.dx, closeTo(-17, 0.0001));
    expect(east.dy, closeTo(0, 0.0001));
    final south = BoardPainter.carriedParcelWorldOffset(100, pi);
    expect(south.dx, closeTo(0, 0.0001));
    expect(south.dy, closeTo(-17, 0.0001));
  });

  test('straight travel advances both tread belts together', () {
    for (final side in <double>[-1, 1]) {
      expect(
        BoardPainter.treadTravel(
          motion: 0.6,
          side: side,
          moving: true,
          turning: false,
          turnDirection: 0,
        ),
        0.6,
      );
    }
  });

  test('an in-place turn drives the tread belts in opposite directions', () {
    final left = BoardPainter.treadTravel(
      motion: 0.75,
      side: -1,
      moving: false,
      turning: true,
      turnDirection: 1,
    );
    final right = BoardPainter.treadTravel(
      motion: 0.75,
      side: 1,
      moving: false,
      turning: true,
      turnDirection: 1,
    );
    expect(left, -0.75);
    expect(right, 0.75);
  });

  test('turn direction reverses both tread belts', () {
    final rightTurn = BoardPainter.treadTravel(
      motion: 0.4,
      side: 1,
      moving: false,
      turning: true,
      turnDirection: 1,
    );
    final leftTurn = BoardPainter.treadTravel(
      motion: 0.4,
      side: 1,
      moving: false,
      turning: true,
      turnDirection: -1,
    );
    expect(leftTurn, -rightTurn);
  });

  test('idle tread belts remain still and motion is clamped', () {
    expect(
      BoardPainter.treadTravel(
        motion: 0.8,
        side: 1,
        moving: false,
        turning: false,
        turnDirection: 0,
      ),
      0,
    );
    expect(
      BoardPainter.treadTravel(
        motion: 2,
        side: 1,
        moving: true,
        turning: false,
        turnDirection: 0,
      ),
      1,
    );
  });

  test('loose hardware only rolls when the robot is nearby', () {
    const cell = GridPosition(1, 1);
    expect(
      BoardPainter.boltRattleAngle(cell: cell, robot: const Offset(4, 4)),
      0,
    );

    final nearby = BoardPainter.boltRattleAngle(
      cell: cell,
      robot: const Offset(1.2, 1),
    );
    expect(nearby.abs(), greaterThan(0.0001));
    expect(nearby.abs(), lessThanOrEqualTo(0.075));
  });
}
