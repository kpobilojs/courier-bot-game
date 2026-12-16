import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/simulation.dart';
import 'package:courier_bot/game/domain/solver.dart';
import 'package:flutter_test/flutter_test.dart';

LevelDefinition _level({
  int width = 4,
  int height = 3,
  Set<GridPosition> walls = const {},
  GridPosition robotStart = const GridPosition(0, 1),
  Direction robotDirection = Direction.east,
  GridPosition parcelPosition = const GridPosition(1, 1),
  GridPosition dockPosition = const GridPosition(3, 1),
  Set<RobotCommand> allowedCommands = const {
    RobotCommand.forward,
    RobotCommand.left,
    RobotCommand.right,
    RobotCommand.action,
  },
  int instructionLimit = 10,
  int procedureSlots = 0,
}) {
  return LevelDefinition(
    schemaVersion: 2,
    id: 'solver-test',
    packId: 'test',
    title: 'Solver test',
    instruction: 'Deliver the parcel.',
    width: width,
    height: height,
    robotStart: robotStart,
    robotDirection: robotDirection,
    parcelPosition: parcelPosition,
    dockPosition: dockPosition,
    walls: walls,
    allowedCommands: allowedCommands,
    instructionLimit: instructionLimit,
    procedureSlots: procedureSlots,
    parCommands: 1,
  );
}

void main() {
  const solver = LevelSolver();
  const simulation = Simulation();

  test('finds the shortest program, and it completes the level', () {
    final report = solver.solve(_level());

    expect(report.solved, isTrue);
    expect(report.parCommands, 5);
    expect(
      simulation.run(_level(), report.program!).outcome,
      SimulationOutcome.completed,
    );
  });

  test('a walled-off dock is reported as unreachable, not as hard', () {
    final report = solver.solve(
      _level(
        walls: {
          const GridPosition(2, 0),
          const GridPosition(2, 1),
          const GridPosition(2, 2),
        },
      ),
    );

    expect(report.reachable, isFalse);
    expect(report.status, SolverStatus.unsolvable);
    expect(report.program, isNull);
  });

  test('a limit set too tight is unsolvable but still reachable', () {
    final report = solver.solve(_level(instructionLimit: 4));

    expect(
      report.reachable,
      isTrue,
      reason: 'The route exists; only the instruction budget forbids it.',
    );
    expect(report.status, SolverStatus.unsolvable);
  });

  test('only allowed commands are used', () {
    final level = _level(
      robotStart: const GridPosition(0, 1),
      parcelPosition: const GridPosition(1, 1),
      dockPosition: const GridPosition(3, 1),
      allowedCommands: const {RobotCommand.forward, RobotCommand.action},
    );
    final report = solver.solve(level);

    expect(report.solved, isTrue);
    for (final command in report.program!.main) {
      expect(level.allowedCommands, contains(command));
    }
  });

  test('the procedure is used when it is the only thing that fits', () {
    // Six cells of corridor, but only five main slots: the two actions and
    // three calls are the only shape that reaches the dock.
    final level = _level(
      width: 7,
      height: 1,
      robotStart: const GridPosition(0, 0),
      parcelPosition: const GridPosition(0, 0),
      dockPosition: const GridPosition(6, 0),
      allowedCommands: const {
        RobotCommand.forward,
        RobotCommand.action,
        RobotCommand.procedure1,
      },
      instructionLimit: 5,
      procedureSlots: 2,
    );
    final report = solver.solve(level);

    expect(report.solved, isTrue);
    expect(report.program!.main, contains(RobotCommand.procedure1));
    expect(report.parCommands, 7);
    expect(
      simulation.run(level, report.program!).outcome,
      SimulationOutcome.completed,
    );
  });

  test('a program that never calls the procedure keeps its slots unused', () {
    // Offering procedure slots must not make the answer longer: the shortest
    // program here is the plain one, and reserving slots it does not use would
    // inflate par.
    final report = solver.solve(
      _level(
        procedureSlots: 4,
        allowedCommands: const {
          RobotCommand.forward,
          RobotCommand.left,
          RobotCommand.right,
          RobotCommand.action,
          RobotCommand.procedure1,
        },
      ),
    );

    expect(report.parCommands, 5);
    expect(report.program!.procedure1, isEmpty);
  });

  test('reachability ignores the instruction limit', () {
    expect(solver.isReachable(_level(instructionLimit: 1)), isTrue);
    expect(
      solver.isReachable(
        _level(
          walls: {
            const GridPosition(2, 0),
            const GridPosition(2, 1),
            const GridPosition(2, 2),
          },
        ),
      ),
      isFalse,
    );
  });

  test('a turn-free level is unreachable when the route needs a turn', () {
    expect(
      solver.isReachable(
        _level(
          dockPosition: const GridPosition(3, 0),
          allowedCommands: const {RobotCommand.forward, RobotCommand.action},
        ),
      ),
      isFalse,
      reason: 'Without turns the robot can only travel along its start row.',
    );
  });
}
