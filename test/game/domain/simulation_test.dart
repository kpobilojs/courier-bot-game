import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:courier_bot/game/domain/robot_state.dart';
import 'package:courier_bot/game/domain/simulation.dart';
import 'package:courier_bot/game/domain/solver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const simulation = Simulation();
  final level = LevelDefinition(
    schemaVersion: 2,
    id: 'test-001',
    packId: 'test',
    title: 'Test delivery',
    instruction: 'Deliver the parcel.',
    width: 5,
    height: 5,
    robotStart: const GridPosition(0, 4),
    robotDirection: Direction.north,
    parcelPosition: const GridPosition(0, 4),
    dockPosition: const GridPosition(2, 2),
    walls: {},
    allowedCommands: RobotCommand.values.toSet(),
    instructionLimit: 7,
    procedureSlots: 2,
    parCommands: 7,
  );
  final procedureLevel = LevelDefinition(
    schemaVersion: 2,
    id: 'test-procedure',
    packId: 'test',
    title: 'Procedure delivery',
    instruction: 'Reuse a two-step procedure.',
    width: 7,
    height: 3,
    robotStart: const GridPosition(0, 1),
    robotDirection: Direction.east,
    parcelPosition: const GridPosition(0, 1),
    dockPosition: const GridPosition(6, 1),
    walls: {},
    allowedCommands: {
      RobotCommand.forward,
      RobotCommand.action,
      RobotCommand.procedure1,
    },
    instructionLimit: 5,
    procedureSlots: 2,
    parCommands: 7,
  );

  test('completes a main-only delivery deterministically', () {
    final program = RobotProgram(
      main: [
        RobotCommand.action,
        RobotCommand.forward,
        RobotCommand.forward,
        RobotCommand.right,
        RobotCommand.forward,
        RobotCommand.forward,
        RobotCommand.action,
      ],
    );

    final first = simulation.run(level, program);
    final second = simulation.run(level, program);

    expect(first.outcome, SimulationOutcome.completed);
    expect(first.finalState.position, const GridPosition(2, 2));
    expect(first.finalState.delivered, isTrue);
    expect(second.outcome, first.outcome);
    expect(second.finalState.position, first.finalState.position);
    expect(second.steps.length, first.steps.length);
    expect(
      second.steps.map((step) => step.address),
      first.steps.map((step) => step.address),
    );
  });

  test('expands Procedure 1 while preserving authored addresses', () {
    final result = simulation.run(
      procedureLevel,
      RobotProgram(
        main: [
          RobotCommand.action,
          RobotCommand.procedure1,
          RobotCommand.procedure1,
          RobotCommand.procedure1,
          RobotCommand.action,
        ],
        procedure1: [RobotCommand.forward, RobotCommand.forward],
      ),
    );

    expect(result.outcome, SimulationOutcome.completed);
    expect(result.finalState.position, const GridPosition(6, 1));
    expect(result.steps, hasLength(11));
    expect(
      result.steps[1].address,
      const InstructionAddress(section: ProgramSection.main, index: 1),
    );
    expect(
      result.steps[2].address,
      const InstructionAddress(section: ProgramSection.procedure1, index: 0),
    );
    expect(
      result.steps[5].address,
      const InstructionAddress(section: ProgramSection.procedure1, index: 0),
    );
  });

  test('rejects a main program over the hard slot limit', () {
    final oversized = RobotProgram(main: List.filled(8, RobotCommand.forward));

    expect(() => simulation.run(level, oversized), throwsArgumentError);
  });

  test('rejects recursive calls from Procedure 1', () {
    final recursive = RobotProgram(
      main: [RobotCommand.procedure1],
      procedure1: [RobotCommand.procedure1],
    );

    expect(() => simulation.run(level, recursive), throwsArgumentError);
  });

  test('stops when the robot leaves the board', () {
    final result = simulation.run(
      level,
      RobotProgram(main: [RobotCommand.left, RobotCommand.forward]),
    );

    expect(result.outcome, SimulationOutcome.blocked);
    expect(result.finalState.position, const GridPosition(0, 4));
  });

  test('rejects action away from parcel and dock', () {
    final result = simulation.run(
      level,
      RobotProgram(main: [RobotCommand.forward, RobotCommand.action]),
    );

    expect(result.outcome, SimulationOutcome.invalidAction);
    expect(result.finalState.position, const GridPosition(0, 3));
  });

  group('terrain', () {
    LevelDefinition iceLevel({
      Set<GridPosition> ice = const {},
      Map<GridPosition, Direction> conveyors = const {},
      Set<GridPosition> walls = const {},
      GridPosition dock = const GridPosition(6, 0),
      int width = 7,
      int height = 3,
    }) {
      return LevelDefinition(
        schemaVersion: 3,
        id: 'terrain',
        packId: 'test',
        title: 'Terrain',
        instruction: 'Deliver the parcel.',
        width: width,
        height: height,
        robotStart: const GridPosition(0, 0),
        robotDirection: Direction.east,
        parcelPosition: const GridPosition(0, 0),
        dockPosition: dock,
        walls: walls,
        ice: ice,
        conveyors: conveyors,
        allowedCommands: const {
          RobotCommand.forward,
          RobotCommand.left,
          RobotCommand.right,
          RobotCommand.action,
        },
        instructionLimit: 12,
        procedureSlots: 0,
        parCommands: 3,
      );
    }

    test('one Forward crosses a whole field of ice', () {
      final level = iceLevel(
        ice: {for (var x = 1; x < 6; x++) GridPosition(x, 0)},
      );
      final result = const Simulation().run(
        level,
        RobotProgram(main: [RobotCommand.forward]),
      );

      expect(result.finalState.position, const GridPosition(6, 0));
    });

    test('a slide stops against a wall, on the last ice tile', () {
      final level = iceLevel(
        ice: {for (var x = 1; x < 5; x++) GridPosition(x, 0)},
        walls: {const GridPosition(5, 0)},
        dock: const GridPosition(4, 1),
      );
      final result = const Simulation().run(
        level,
        RobotProgram(main: [RobotCommand.forward]),
      );

      expect(result.finalState.position, const GridPosition(4, 0));
      expect(
        result.outcome,
        isNot(SimulationOutcome.blocked),
        reason: 'Running out of ice is not the instruction failing.',
      );
    });

    test('ice keeps the direction the robot brought to it', () {
      final level = iceLevel(
        width: 5,
        height: 5,
        ice: {const GridPosition(2, 1), const GridPosition(2, 2)},
        dock: const GridPosition(2, 4),
      );
      final result = const Simulation().run(
        level,
        RobotProgram(
          main: [
            RobotCommand.forward,
            RobotCommand.forward,
            RobotCommand.right,
            RobotCommand.forward,
          ],
        ),
      );

      expect(result.finalState.position, const GridPosition(2, 3));
      expect(result.finalState.direction, Direction.south);
    });

    test('a conveyor imposes its own travel but never turns the robot', () {
      final level = iceLevel(
        width: 5,
        height: 5,
        conveyors: {
          const GridPosition(1, 0): Direction.east,
          const GridPosition(2, 0): Direction.south,
          const GridPosition(2, 1): Direction.south,
        },
        dock: const GridPosition(2, 2),
      );
      final result = const Simulation().run(
        level,
        RobotProgram(main: [RobotCommand.forward]),
      );

      // East then a corner south: the belt decides where the robot goes.
      expect(result.finalState.position, const GridPosition(2, 2));
      expect(
        result.finalState.direction,
        Direction.east,
        reason:
            'A belt carries the robot and does not rotate it (D-057). It '
            'boarded facing east, so it is set down facing east however many '
            'corners the belt turned on the way.',
      );
    });

    test('a belt that runs into a wall sets the robot down on it', () {
      final level = iceLevel(
        conveyors: {const GridPosition(1, 0): Direction.east},
        walls: {const GridPosition(2, 0)},
        dock: const GridPosition(1, 1),
      );
      final result = const Simulation().run(
        level,
        RobotProgram(main: [RobotCommand.forward]),
      );

      expect(result.finalState.position, const GridPosition(1, 0));
    });

    test('a level whose belts loop is rejected before it can be played', () {
      expect(
        () => iceLevel(
          width: 4,
          height: 4,
          conveyors: {
            const GridPosition(1, 1): Direction.east,
            const GridPosition(2, 1): Direction.south,
            const GridPosition(2, 2): Direction.west,
            const GridPosition(1, 2): Direction.north,
          },
          dock: const GridPosition(3, 3),
        ),
        throwsFormatException,
      );
    });

    test('terrain may not sit under the robot, the parcel or the dock', () {
      expect(
        () => iceLevel(ice: {const GridPosition(6, 0)}),
        throwsFormatException,
      );
      expect(
        () => iceLevel(ice: {const GridPosition(0, 0)}),
        throwsFormatException,
      );
    });

    test('a schema 2 level may not carry terrain', () {
      expect(
        () => LevelDefinition(
          schemaVersion: 2,
          id: 'terrain',
          packId: 'test',
          title: 'Terrain',
          instruction: 'Deliver the parcel.',
          width: 4,
          height: 3,
          robotStart: const GridPosition(0, 0),
          robotDirection: Direction.east,
          parcelPosition: const GridPosition(0, 0),
          dockPosition: const GridPosition(3, 0),
          walls: const {},
          ice: {const GridPosition(1, 0)},
          allowedCommands: const {RobotCommand.forward, RobotCommand.action},
          instructionLimit: 6,
          procedureSlots: 0,
          parCommands: 3,
        ),
        throwsFormatException,
      );
    });
  });

  group('balloons', () {
    LevelDefinition balloonLevel({
      Set<GridPosition>? balloons,
      GridPosition dock = const GridPosition(3, 0),
      int limit = 10,
    }) {
      return LevelDefinition(
        schemaVersion: 4,
        id: 'balloon',
        packId: 'test',
        title: 'Balloon',
        instruction: 'Deliver the parcel.',
        width: 4,
        height: 3,
        robotStart: const GridPosition(0, 0),
        robotDirection: Direction.east,
        parcelPosition: const GridPosition(0, 0),
        dockPosition: dock,
        walls: const {},
        balloons: balloons ?? {const GridPosition(1, 0)},
        allowedCommands: const {
          RobotCommand.forward,
          RobotCommand.left,
          RobotCommand.right,
          RobotCommand.action,
        },
        instructionLimit: limit,
        procedureSlots: 0,
        parCommands: 5,
      );
    }

    RobotState after(LevelDefinition level, List<RobotCommand> commands) {
      return const Simulation()
          .run(level, RobotProgram(main: commands))
          .finalState;
    }

    test('the bump bursts it, leaves the robot put, and the run goes on', () {
      final level = balloonLevel();
      final result = const Simulation().run(
        level,
        RobotProgram(main: [RobotCommand.forward]),
      );

      expect(result.finalState.position, const GridPosition(0, 0));
      expect(result.finalState.isPopped(const GridPosition(1, 0)), isTrue);
      expect(
        result.outcome,
        SimulationOutcome.objectiveNotMet,
        reason:
            'Bursting one is the instruction working, not failing. Ending '
            'the run here would make the cell it opened unreachable.',
      );
    });

    test('the next Forward goes through', () {
      final state = after(balloonLevel(), [
        RobotCommand.forward,
        RobotCommand.forward,
      ]);

      expect(state.position, const GridPosition(1, 0));
    });

    test('a burst balloon stays burst for the rest of the run', () {
      final level = balloonLevel();
      final state = after(level, [
        RobotCommand.forward,
        RobotCommand.forward,
        RobotCommand.right,
        RobotCommand.right,
        RobotCommand.forward,
        RobotCommand.right,
        RobotCommand.right,
        RobotCommand.forward,
      ]);

      expect(
        state.position,
        const GridPosition(1, 0),
        reason: 'Coming back through the gap must not need another bump.',
      );
    });

    test('a run starts with every balloon whole', () {
      expect(
        const Simulation().initialState(balloonLevel()).poppedBalloons,
        isEmpty,
      );
    });

    test('a balloon slid into bursts, and throws the robot back', () {
      final level = LevelDefinition(
        schemaVersion: 4,
        id: 'balloon-ice',
        packId: 'test',
        title: 'Balloon',
        instruction: 'Deliver the parcel.',
        width: 5,
        height: 3,
        robotStart: const GridPosition(0, 0),
        robotDirection: Direction.east,
        parcelPosition: const GridPosition(0, 0),
        dockPosition: const GridPosition(4, 0),
        walls: const {},
        ice: {const GridPosition(1, 0), const GridPosition(2, 0)},
        balloons: {const GridPosition(3, 0)},
        allowedCommands: const {RobotCommand.forward, RobotCommand.action},
        instructionLimit: 10,
        procedureSlots: 0,
        parCommands: 5,
      );

      // What bursts a balloon is the momentum of whatever hits it, not grip
      // underneath, so arriving at speed bursts it exactly as walking into it
      // does. Ice then has nothing to absorb the bounce: the robot is thrown
      // back down its own path and slides until it is off the ice (D-058).
      final first = after(level, [RobotCommand.forward]);
      expect(first.position, const GridPosition(0, 0));
      expect(first.poppedBalloons, {const GridPosition(3, 0)});
      expect(
        first.direction,
        Direction.east,
        reason: 'thrown backwards, not turned round: it never chose to turn',
      );

      // And the second run through goes over the cell the balloon held.
      final second = after(level, [RobotCommand.forward, RobotCommand.forward]);
      expect(second.position, const GridPosition(3, 0));
    });

    test('a balloon hit off the ice bursts without throwing anything', () {
      // No ice under it: it walks up and pushes, which is the case that always
      // worked. The two now agree, which is the point of the change -- the
      // same hit on the same cell used to burst the balloon one way round and
      // leave it whole the other.
      final level = balloonLevel();
      final walked = after(level, [RobotCommand.forward, RobotCommand.forward]);

      expect(walked.poppedBalloons, isNotEmpty);
    });

    test('the solver knows a balloon is a way through', () {
      const solver = LevelSolver();

      expect(solver.solve(balloonLevel()).parCommands, 6);
      expect(
        solver
            .solve(balloonLevel(balloons: const <GridPosition>{}))
            .parCommands,
        5,
        reason:
            'Without it the cell is simply open, so it costs one Forward '
            'fewer.',
      );
    });
  });
}
