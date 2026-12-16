import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

/// A belt carries the robot several cells inside one `forward`, and the step
/// history records only where it came to rest -- which is right, because that
/// is the cell the player reasons about. What was missing is the way it took.
///
/// Without it the drawn route joined the cell before the belt to the cell after
/// it with one straight line: across squares the robot never entered, and
/// cutting the corner wherever the belt turned one.
void main() {
  const simulation = Simulation();

  LevelDefinition belt() {
    return LevelDefinition(
      schemaVersion: 3,
      id: 'belt-path',
      packId: 'test',
      title: 'Belt',
      instruction: 'Deliver the parcel.',
      width: 4,
      height: 4,
      robotStart: const GridPosition(0, 0),
      robotDirection: Direction.east,
      parcelPosition: const GridPosition(0, 3),
      dockPosition: const GridPosition(3, 3),
      walls: const {},
      // Onto the belt at (1,0), south to (1,2), then a corner east to (2,2).
      conveyors: {
        const GridPosition(1, 0): Direction.south,
        const GridPosition(1, 1): Direction.south,
        const GridPosition(1, 2): Direction.east,
      },
      allowedCommands: const {RobotCommand.forward, RobotCommand.action},
      instructionLimit: 5,
      procedureSlots: 0,
      parCommands: 5,
    );
  }

  test('a carried move reports every cell it passed through', () {
    final level = belt();
    final applied = simulation.applyCommand(
      level,
      simulation.initialState(level),
      RobotCommand.forward,
    );

    expect(applied.state.position, const GridPosition(2, 2));
    expect(applied.traversed, const [
      GridPosition(1, 0),
      GridPosition(1, 1),
      GridPosition(1, 2),
      GridPosition(2, 2),
    ]);
  });

  test('the way it took is a walk, one square at a time', () {
    final level = belt();
    final applied = simulation.applyCommand(
      level,
      simulation.initialState(level),
      RobotCommand.forward,
    );

    // The property the straight line broke: every consecutive pair is
    // orthogonally adjacent, so nothing can be drawn across a square the robot
    // was never on.
    final path = [level.robotStart, ...applied.traversed];
    for (var i = 1; i < path.length; i++) {
      final step =
          (path[i].x - path[i - 1].x).abs() + (path[i].y - path[i - 1].y).abs();
      expect(step, 1, reason: 'jumped from ${path[i - 1]} to ${path[i]}');
    }
  });

  test('a plain forward reports nothing, because it has nothing to add', () {
    final level = LevelDefinition(
      schemaVersion: 3,
      id: 'no-terrain',
      packId: 'test',
      title: 'Plain',
      instruction: 'Deliver the parcel.',
      width: 3,
      height: 3,
      robotStart: const GridPosition(0, 0),
      robotDirection: Direction.east,
      parcelPosition: const GridPosition(2, 0),
      dockPosition: const GridPosition(2, 2),
      walls: const {},
      allowedCommands: const {RobotCommand.forward, RobotCommand.action},
      instructionLimit: 5,
      procedureSlots: 0,
      parCommands: 5,
    );
    final applied = simulation.applyCommand(
      level,
      simulation.initialState(level),
      RobotCommand.forward,
    );
    expect(applied.state.position, const GridPosition(1, 0));
    expect(applied.traversed, isEmpty);
  });
}
