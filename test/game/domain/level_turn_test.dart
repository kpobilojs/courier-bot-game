import 'dart:io';

import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/solver.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:flutter_test/flutter_test.dart';

/// A quarter turn has to be a *rotation*, not merely a rearrangement.
///
/// The whole orientation feature rests on it: the board is presented turned
/// while the session keeps running on the level as authored, so if the turn
/// lost or moved anything the player would be looking at a different puzzle
/// from the one they are playing.
///
/// Four turns returning the original is the strongest cheap statement of that.
/// A transform that drops a wall, mirrors instead of rotating, or gets the
/// direction map wrong cannot survive it.
Future<List<LevelDefinition>> _catalogue() async {
  const loader = LevelLoader();
  final levels = <LevelDefinition>[];
  for (final path in LevelCatalog.allPaths) {
    levels.add(
      loader.decode(await File(path).readAsString(), sourceName: path),
    );
  }
  return levels;
}

void _expectSame(LevelDefinition a, LevelDefinition b, String reason) {
  expect(b.width, a.width, reason: reason);
  expect(b.height, a.height, reason: reason);
  expect(b.robotStart, a.robotStart, reason: reason);
  expect(b.robotDirection, a.robotDirection, reason: reason);
  expect(b.parcelPosition, a.parcelPosition, reason: reason);
  expect(b.dockPosition, a.dockPosition, reason: reason);
  expect(b.walls, a.walls, reason: reason);
  expect(b.ice, a.ice, reason: reason);
  expect(b.conveyors, a.conveyors, reason: reason);
  expect(b.balloons, a.balloons, reason: reason);
  expect(b.turntables, a.turntables, reason: reason);
}

void main() {
  test('four quarter turns return every level unchanged', () async {
    final levels = await _catalogue();
    // Against the catalogue rather than a number typed here: a level added to
    // one and not the other is the mistake worth catching, and a hard number
    // only catches it by being edited, which is the same as not catching it.
    expect(levels, hasLength(LevelCatalog.allPaths.length));
    expect(levels.length, greaterThanOrEqualTo(42));
    for (final level in levels) {
      final round = level
          .turnedClockwise()
          .turnedClockwise()
          .turnedClockwise()
          .turnedClockwise();
      _expectSame(level, round, 'four turns changed ${level.id}');
    }
  });

  test('one turn transposes the board and takes everything with it', () async {
    final levels = await _catalogue();
    for (final level in levels) {
      final turned = level.turnedClockwise();
      expect(turned.width, level.height, reason: level.id);
      expect(turned.height, level.width, reason: level.id);
      expect(turned.walls, hasLength(level.walls.length), reason: level.id);
      expect(turned.ice, hasLength(level.ice.length), reason: level.id);
      expect(
        turned.conveyors,
        hasLength(level.conveyors.length),
        reason: level.id,
      );
      expect(
        turned.balloons,
        hasLength(level.balloons.length),
        reason: level.id,
      );
      // Every cell must land inside the new board, which is what catches an
      // off-by-one in the axis swap.
      for (final cell in [
        turned.robotStart,
        turned.parcelPosition,
        turned.dockPosition,
        ...turned.walls,
        ...turned.ice,
        ...turned.balloons,
        ...turned.conveyors.keys,
      ]) {
        expect(turned.contains(cell), isTrue, reason: '${level.id} $cell');
      }
    }
  });

  test('the corner map is the one a clockwise turn makes', () {
    // Stated concretely rather than left to the general property: top-left goes
    // to top-right, and north becomes east. A mirror passes every count-based
    // check above and fails this.
    final level = LevelDefinition(
      schemaVersion: 2,
      id: 'turn',
      packId: 'test',
      title: 'Turn',
      instruction: '.',
      width: 3,
      height: 2,
      robotStart: const GridPosition(0, 0),
      robotDirection: Direction.north,
      parcelPosition: const GridPosition(2, 0),
      dockPosition: const GridPosition(0, 1),
      walls: const {},
      allowedCommands: const {RobotCommand.forward, RobotCommand.action},
      instructionLimit: 1,
      procedureSlots: 0,
      parCommands: 1,
    );
    final turned = level.turnedClockwise();
    expect(turned.width, 2);
    expect(turned.height, 3);
    expect(turned.robotStart, const GridPosition(1, 0));
    expect(turned.robotDirection, Direction.east);
    expect(turned.parcelPosition, const GridPosition(1, 2));
    expect(turned.dockPosition, const GridPosition(0, 0));
  });

  test('a turned level is the same puzzle to the solver', () async {
    // The claim the whole feature rests on, checked rather than argued: the
    // shortest program is the same sequence of commands, so par and its
    // difficulty are untouched by the turn.
    const solver = LevelSolver();
    final levels = await _catalogue();
    for (final level in levels.take(8)) {
      final before = solver.solve(level);
      final after = solver.solve(level.turnedClockwise());
      expect(after.status, before.status, reason: level.id);
      expect(after.parCommands, before.parCommands, reason: level.id);
      expect(
        after.program?.main.map((c) => c.name).toList(),
        before.program?.main.map((c) => c.name).toList(),
        reason: '${level.id}: the turn changed the shortest program',
      );
      expect(
        after.program?.procedure1.map((c) => c.name).toList(),
        before.program?.procedure1.map((c) => c.name).toList(),
        reason: '${level.id}: the turn changed the procedure',
      );
    }
  });
}
