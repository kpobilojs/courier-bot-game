import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:courier_bot/game/domain/robot_state.dart';
import 'package:courier_bot/game/domain/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

/// The turntable is the only cell that changes a facing.
///
/// Ice preserves one and a belt carries without rotating (D-057), so this is
/// where a player goes when they want to be pointing somewhere else without
/// spending a command on it (D-059).
LevelDefinition _level({
  Map<GridPosition, TurnSense> turntables = const {},
  Set<GridPosition> ice = const {},
  Map<GridPosition, Direction> conveyors = const {},
  GridPosition robot = const GridPosition(0, 4),
  Direction facing = Direction.north,
  int limit = 14,
}) {
  return LevelDefinition(
    schemaVersion: 5,
    id: 'turntable-test',
    packId: 'test',
    title: 'Turntable',
    instruction: 'Deliver the parcel.',
    width: 5,
    height: 5,
    robotStart: robot,
    robotDirection: facing,
    parcelPosition: const GridPosition(0, 3),
    dockPosition: const GridPosition(4, 0),
    walls: const {},
    ice: ice,
    conveyors: conveyors,
    turntables: turntables,
    allowedCommands: const {
      RobotCommand.forward,
      RobotCommand.left,
      RobotCommand.right,
      RobotCommand.action,
    },
    instructionLimit: limit,
    procedureSlots: 0,
    parCommands: 1,
  );
}

RobotState _after(LevelDefinition level, List<RobotCommand> commands) {
  return const Simulation().run(level, RobotProgram(main: commands)).finalState;
}

void main() {
  test('driving onto a plate turns the robot and leaves it there', () {
    final level = _level(
      turntables: {const GridPosition(0, 0): TurnSense.right},
    );

    // Four forwards up the left column: the fourth lands on the plate.
    final state = _after(level, [
      RobotCommand.forward,
      RobotCommand.forward,
      RobotCommand.forward,
      RobotCommand.forward,
    ]);

    expect(state.position, const GridPosition(0, 0), reason: 'it stays on it');
    expect(state.direction, Direction.east, reason: 'north turned right');
  });

  test('a plate turns on arrival only, so leaving it is a plain step', () {
    final level = _level(
      turntables: {const GridPosition(0, 0): TurnSense.right},
    );

    final onIt = _after(level, List.filled(4, RobotCommand.forward));
    final off = _after(level, List.filled(5, RobotCommand.forward));

    expect(onIt.direction, Direction.east);
    expect(
      off.position,
      const GridPosition(1, 0),
      reason: 'it drove east off the plate',
    );
    expect(
      off.direction,
      Direction.east,
      reason: 'a second turn here would make the cell impossible to leave',
    );
  });

  test('left and right are different cells, not one cell drawn twice', () {
    final right = _after(
      _level(turntables: {const GridPosition(0, 0): TurnSense.right}),
      List.filled(4, RobotCommand.forward),
    );
    final left = _after(
      _level(turntables: {const GridPosition(0, 0): TurnSense.left}),
      List.filled(4, RobotCommand.forward),
    );

    expect(right.direction, Direction.east);
    expect(left.direction, Direction.west);
  });

  test('the turn is relative, so the same plate does two jobs', () {
    // The owner's level: one plate driven over twice, from two headings. A
    // plate that named an absolute direction could not do this -- it would put
    // the robot on the same heading both times, and the second visit would be
    // wasted.
    final level = _level(
      turntables: {const GridPosition(2, 2): TurnSense.right},
      robot: const GridPosition(2, 4),
    );

    // Arriving from the south, heading north.
    final fromSouth = _after(level, [
      RobotCommand.forward,
      RobotCommand.forward,
    ]);
    expect(fromSouth.position, const GridPosition(2, 2));
    expect(fromSouth.direction, Direction.east);

    // And arriving at the same plate from the west, heading east: it drives
    // off eastward, comes back round, and is turned to a different heading.
    final fromWest = _after(
      _level(
        turntables: {const GridPosition(2, 2): TurnSense.right},
        robot: const GridPosition(0, 2),
        facing: Direction.east,
      ),
      [RobotCommand.forward, RobotCommand.forward],
    );
    expect(fromWest.position, const GridPosition(2, 2));
    expect(
      fromWest.direction,
      Direction.south,
      reason: 'the same plate, a different arrival, a different exit',
    );
  });

  test('a slide ends on a plate, turned', () {
    // The one way a slide can change a facing: ice at (0,3) and (0,2), the
    // plate at (0,1). One forward slides two cells and comes to rest turned.
    final level = LevelDefinition(
      schemaVersion: 5,
      id: 'slide',
      packId: 'test',
      title: 'Slide',
      instruction: 'Deliver the parcel.',
      width: 5,
      height: 5,
      robotStart: const GridPosition(0, 4),
      robotDirection: Direction.north,
      parcelPosition: const GridPosition(4, 4),
      dockPosition: const GridPosition(4, 0),
      walls: const {},
      ice: {const GridPosition(0, 3), const GridPosition(0, 2)},
      turntables: {const GridPosition(0, 1): TurnSense.right},
      allowedCommands: const {
        RobotCommand.forward,
        RobotCommand.left,
        RobotCommand.right,
        RobotCommand.action,
      },
      instructionLimit: 14,
      procedureSlots: 0,
      parCommands: 1,
    );

    final state = _after(level, [RobotCommand.forward]);

    expect(state.position, const GridPosition(0, 1));
    expect(
      state.direction,
      Direction.east,
      reason: 'the slide ended on the plate and the plate turned it',
    );
  });

  test('a belt sets the robot down on a plate, turned', () {
    final level = LevelDefinition(
      schemaVersion: 5,
      id: 'belt',
      packId: 'test',
      title: 'Belt',
      instruction: 'Deliver the parcel.',
      width: 5,
      height: 5,
      robotStart: const GridPosition(0, 4),
      robotDirection: Direction.north,
      parcelPosition: const GridPosition(4, 4),
      dockPosition: const GridPosition(4, 0),
      walls: const {},
      conveyors: {
        const GridPosition(0, 3): Direction.north,
        const GridPosition(0, 2): Direction.north,
      },
      turntables: {const GridPosition(0, 1): TurnSense.left},
      allowedCommands: const {
        RobotCommand.forward,
        RobotCommand.left,
        RobotCommand.right,
        RobotCommand.action,
      },
      instructionLimit: 14,
      procedureSlots: 0,
      parCommands: 1,
    );

    final state = _after(level, [RobotCommand.forward]);

    expect(state.position, const GridPosition(0, 1));
    expect(state.direction, Direction.west, reason: 'north turned left');
  });

  test('a level that hides a turntable from an older reader is rejected', () {
    expect(
      () => LevelDefinition(
        schemaVersion: 4,
        id: 'old',
        packId: 'test',
        title: 'Old',
        instruction: 'Deliver the parcel.',
        width: 3,
        height: 3,
        robotStart: const GridPosition(0, 0),
        robotDirection: Direction.east,
        parcelPosition: const GridPosition(0, 1),
        dockPosition: const GridPosition(2, 2),
        walls: const {},
        turntables: {const GridPosition(1, 1): TurnSense.left},
        allowedCommands: const {RobotCommand.forward, RobotCommand.action},
        instructionLimit: 6,
        procedureSlots: 0,
        parCommands: 6,
      ),
      throwsFormatException,
      reason: 'a schema 4 reader would play it as plain floor',
    );
  });

  test('the robot, the parcel and the dock may not stand on a plate', () {
    expect(
      () => _level(turntables: {const GridPosition(0, 4): TurnSense.left}),
      throwsFormatException,
    );
    expect(
      () => _level(turntables: {const GridPosition(0, 3): TurnSense.left}),
      throwsFormatException,
    );
    expect(
      () => _level(turntables: {const GridPosition(4, 0): TurnSense.left}),
      throwsFormatException,
    );
  });
}
