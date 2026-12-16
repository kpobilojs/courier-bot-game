import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/board_decor.dart';
import 'package:courier_bot/game/presentation/board_painter.dart';
import 'package:flutter_test/flutter_test.dart';

LevelDefinition _level({
  String id = 'decor-test',
  int width = 5,
  int height = 5,
  Set<GridPosition> walls = const {},
  Map<GridPosition, TurnSense> turntables = const {},
  GridPosition robotStart = const GridPosition(0, 0),
  GridPosition parcelPosition = const GridPosition(0, 0),
  GridPosition dockPosition = const GridPosition(4, 4),
}) {
  return LevelDefinition(
    // A turntable is schema 5: an older reader would draw plain floor there
    // and play a different game, so the level has to declare it.
    schemaVersion: turntables.isEmpty ? 2 : 5,
    id: id,
    packId: 'test',
    title: 'Decor test',
    instruction: 'Deliver the parcel.',
    width: width,
    height: height,
    robotStart: robotStart,
    robotDirection: Direction.east,
    parcelPosition: parcelPosition,
    dockPosition: dockPosition,
    walls: walls,
    turntables: turntables,
    allowedCommands: const {RobotCommand.forward, RobotCommand.action},
    instructionLimit: 12,
    procedureSlots: 0,
    parCommands: 8,
  );
}

void main() {
  _escapeTests();
  _lifeTests();

  test('decoration never lands on a turntable', () {
    // Every cell of a 5x5 board a disc, bar the three the robot, the parcel
    // and the dock stand on, which the level model keeps as plain floor. That
    // leaves the rule nowhere to put anything, so it puts nothing.
    const start = GridPosition(0, 0);
    const dock = GridPosition(4, 4);
    final everywhere = <GridPosition, TurnSense>{
      for (var y = 0; y < 5; y++)
        for (var x = 0; x < 5; x++)
          if (GridPosition(x, y) != start && GridPosition(x, y) != dock)
            GridPosition(x, y): x.isEven ? TurnSense.left : TurnSense.right,
    };
    expect(BoardDecor.forLevel(_level(turntables: everywhere)).items, isEmpty);

    // And one disc on an otherwise open board, asked enough times that a rule
    // which merely made it unlikely would be caught: the level id seeds the
    // shuffle, so a new id is a new deal.
    for (var i = 0; i < 60; i++) {
      final level = _level(
        id: 'decor-turntable-$i',
        turntables: {const GridPosition(2, 2): TurnSense.left},
      );
      expect(
        BoardDecor.forLevel(level).items.map((item) => item.cell),
        isNot(contains(const GridPosition(2, 2))),
        reason: 'deal $i put litter on the disc',
      );
    }
  });

  test('the same level always gets the same decoration', () {
    final level = _level();
    final first = BoardDecor.forLevel(level);
    final second = BoardDecor.forLevel(_level());

    expect(first.items.length, second.items.length);
    for (var i = 0; i < first.items.length; i++) {
      final a = first.items[i];
      final b = second.items[i];
      expect(
        a.cell,
        b.cell,
        reason:
            'A floor that reshuffles itself between '
            'builds would pull the eye away from the puzzle.',
      );
      expect(a.kind, b.kind);
      expect(a.dx, b.dx);
      expect(a.dy, b.dy);
      expect(a.variant, b.variant);
    }
  });

  test('different levels get different decoration', () {
    final a = BoardDecor.forLevel(_level(id: 'pack-a-01'));
    final b = BoardDecor.forLevel(_level(id: 'pack-a-02'));

    expect(
      a.items.map((item) => item.cell).toList(),
      isNot(b.items.map((item) => item.cell).toList()),
      reason:
          'Every board looking identically littered would read as a '
          'texture rather than as a place.',
    );
  });

  test('decoration never lands on a cell that carries a rule', () {
    final level = _level(
      width: 6,
      height: 6,
      robotStart: const GridPosition(0, 5),
      parcelPosition: const GridPosition(2, 3),
      dockPosition: const GridPosition(5, 0),
      walls: {for (var x = 0; x < 6; x++) GridPosition(x, 2)},
    );
    final decor = BoardDecor.forLevel(level);

    expect(decor.items, isNotEmpty);
    for (final item in decor.items) {
      expect(level.walls.contains(item.cell), isFalse);
      expect(item.cell, isNot(level.dockPosition));
      expect(item.cell, isNot(level.parcelPosition));
      expect(item.cell, isNot(level.robotStart));
    }
  });

  test('decoration keeps clear of the cells around the dock', () {
    final level = _level(width: 6, height: 6);
    final dock = level.dockPosition;

    for (final item in BoardDecor.forLevel(level).items) {
      final distance =
          (item.cell.x - dock.x).abs() + (item.cell.y - dock.y).abs();
      expect(
        distance,
        greaterThan(1),
        reason:
            'Litter beside the dock competes with the one cell the '
            'player is aiming at.',
      );
    }
  });

  test('stays inside the board and within the item budget', () {
    for (final id in ['a', 'bb', 'ccc', 'level-07', 'starter-01']) {
      final level = _level(
        id: id,
        width: 4,
        height: 4,
        dockPosition: const GridPosition(3, 3),
      );
      final decor = BoardDecor.forLevel(level);

      expect(decor.items.length, lessThanOrEqualTo(BoardDecor.maxItems));
      final cells = decor.items.map((item) => item.cell).toSet();
      expect(
        cells.length,
        decor.items.length,
        reason:
            'Two items in one cell '
            'would stack into a shape that looks deliberate.',
      );
      for (final item in decor.items) {
        expect(level.contains(item.cell), isTrue);
        if (item.kind == DecorKind.paper) {
          // The paper ball is meant to be driven over, so it lies near the
          // middle where the route passes -- and not exactly on the mark,
          // because a ball placed dead centre reads as placed.
          expect(item.dx.abs(), lessThan(0.07));
          expect(item.dy.abs(), lessThan(0.07));
        } else {
          // In a corner, not near the middle: the route runs through cell
          // centres, and litter with a line through it reads as meaningful.
          expect(item.dx.abs(), inInclusiveRange(0.26, 0.34));
          expect(item.dy.abs(), inInclusiveRange(0.26, 0.34));
        }
        expect(item.variant, inInclusiveRange(0, 2));
      }
    }
  });

  test('decoration never lands on terrain', () {
    final level = LevelDefinition(
      schemaVersion: 3,
      id: 'decor-terrain',
      packId: 'test',
      title: 'Decor test',
      instruction: 'Deliver the parcel.',
      width: 6,
      height: 6,
      robotStart: const GridPosition(0, 0),
      robotDirection: Direction.east,
      parcelPosition: const GridPosition(0, 0),
      dockPosition: const GridPosition(5, 5),
      walls: const {},
      ice: {for (var x = 1; x < 5; x++) GridPosition(x, 1)},
      conveyors: {
        for (var x = 1; x < 5; x++) GridPosition(x, 3): Direction.east,
      },
      allowedCommands: const {RobotCommand.forward, RobotCommand.action},
      instructionLimit: 12,
      procedureSlots: 0,
      parCommands: 8,
    );

    for (final item in BoardDecor.forLevel(level).items) {
      expect(level.ice.contains(item.cell), isFalse);
      expect(level.conveyors.containsKey(item.cell), isFalse);
    }
  });

  test('a board with no free cells simply has no decoration', () {
    final level = _level(
      width: 3,
      height: 3,
      robotStart: const GridPosition(0, 0),
      parcelPosition: const GridPosition(0, 0),
      dockPosition: const GridPosition(1, 1),
      walls: {
        const GridPosition(0, 2),
        const GridPosition(2, 0),
        const GridPosition(2, 2),
      },
    );

    expect(BoardDecor.forLevel(level).items, isEmpty);
  });
}

void _escapeTests() {
  // A corridor the robot drives east along, walled north and south:
  //
  //     # # # # #
  //     R . x . D
  //     # # # # #
  LevelDefinition corridor() => _level(
    id: 'corridor',
    width: 5,
    height: 3,
    walls: {
      for (var x = 0; x < 5; x++) ...[GridPosition(x, 0), GridPosition(x, 2)],
    },
    robotStart: const GridPosition(0, 1),
    parcelPosition: const GridPosition(0, 1),
    dockPosition: const GridPosition(4, 1),
  );

  GridPosition? escape(
    LevelDefinition level,
    GridPosition cell,
    Offset robot,
    Offset travel,
  ) {
    return BoardPainter.critterEscape(
      level: level,
      parcel: null,
      cell: cell,
      robot: robot,
      travel: travel,
    );
  }

  test('a critter driven over darts out behind the robot', () {
    // Robot standing on the critter's own square, still heading east.
    expect(
      escape(
        corridor(),
        const GridPosition(2, 1),
        const Offset(2, 1),
        const Offset(1, 0),
      ),
      const GridPosition(1, 1),
    );
  });

  test('a critter never flees along the robot\'s heading', () {
    // Approaching from one square west. Straight ahead is open floor, but
    // ahead of a thing bearing down on you is not an escape.
    expect(
      escape(
        _level(
          id: 'open',
          width: 5,
          height: 1,
          dockPosition: const GridPosition(4, 0),
        ),
        const GridPosition(2, 0),
        const Offset(1, 0),
        const Offset(1, 0),
      ),
      const GridPosition(1, 0),
    );
  });

  test('a wall behind sends the critter sideways instead', () {
    // Robot heading south onto the critter, with the square behind it walled.
    final level = _level(
      id: 'wall-behind',
      width: 3,
      height: 3,
      walls: {const GridPosition(1, 0)},
      robotStart: const GridPosition(0, 0),
      parcelPosition: const GridPosition(0, 0),
      dockPosition: const GridPosition(2, 2),
    );
    final refuge = escape(
      level,
      const GridPosition(1, 1),
      const Offset(1, 1),
      const Offset(0, 1),
    );
    expect(refuge, isIn(const [GridPosition(0, 1), GridPosition(2, 1)]));
  });

  test('a boxed-in critter stays where it is', () {
    final level = _level(
      id: 'boxed',
      width: 3,
      height: 3,
      walls: {
        const GridPosition(0, 1),
        const GridPosition(2, 1),
        const GridPosition(1, 0),
      },
      robotStart: const GridPosition(0, 0),
      parcelPosition: const GridPosition(0, 0),
      // The only remaining neighbour is the dock, which is never a refuge.
      dockPosition: const GridPosition(1, 2),
    );
    expect(
      escape(
        level,
        const GridPosition(1, 1),
        const Offset(1, 1),
        const Offset(0, 1),
      ),
      isNull,
    );
  });
}

void _lifeTests() {
  test('the three critter temperaments are actually three', () {
    // Half way through the dash, each temperament should be somewhere
    // different: bolted ahead, still hanging back, or barely started.
    final darts = BoardPainter.critterPace(0, 0.5);
    final hesitates = BoardPainter.critterPace(1, 0.5);
    final sluggish = BoardPainter.critterPace(2, 0.5);

    // Bolting is ahead of freezing -- that is the whole point of the pair.
    expect(darts, greaterThan(hesitates + 0.2));
    // And all three are visibly apart, rather than one curve drawn thrice.
    // The lazy one is not simply "the slowest": half way through it is ahead
    // of the one that froze, and it is behind by the end. Both are true of
    // insects and neither is true of a single curve.
    expect((darts - sluggish).abs(), greaterThan(0.1));
    expect((hesitates - sluggish).abs(), greaterThan(0.02));

    // Whatever the temperament, nobody moves before the robot is near and
    // nobody overshoots the corner they are running to.
    for (var variant = 0; variant < 3; variant++) {
      expect(BoardPainter.critterPace(variant, 0), 0);
      expect(BoardPainter.critterPace(variant, 1), lessThanOrEqualTo(1));
    }
    // The sluggish one never gets all the way there, which is the point of it.
    expect(BoardPainter.critterPace(2, 1), lessThan(0.5));
  });

  test('a bolt rattles only while the robot is near, and never far', () {
    const cell = GridPosition(3, 2);
    Offset buzz(Offset robot) =>
        BoardPainter.boltBuzz(cell: cell, robot: robot, cellSize: 100);

    // Out of range: dead still.
    expect(buzz(const Offset(9, 9)), Offset.zero);

    // On the cell: moving, but only by a whisker -- this is a rattle, not a
    // hop, and litter that travels reads as something the player can use.
    final close = buzz(const Offset(3.05, 2));
    expect(close.distance, greaterThan(0));
    expect(close.distance, lessThan(3));

    // Same pose, same offset: the phase comes from where the robot is, not
    // from a clock, so a paused board is a still board.
    expect(buzz(const Offset(3.05, 2)), close);

    // Two bolts under one robot must not buzz in unison.
    final other = BoardPainter.boltBuzz(
      cell: const GridPosition(2, 2),
      robot: const Offset(2.5, 2),
      cellSize: 100,
    );
    final near = BoardPainter.boltBuzz(
      cell: const GridPosition(3, 2),
      robot: const Offset(2.5, 2),
      cellSize: 100,
    );
    expect((other - near).distance, greaterThan(0.01));
  });
}
