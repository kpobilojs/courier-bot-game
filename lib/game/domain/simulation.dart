import 'command.dart';
import 'direction.dart';
import 'grid_position.dart';
import 'level_definition.dart';
import 'program.dart';
import 'robot_state.dart';

enum SimulationOutcome {
  completed,
  blocked,
  invalidAction,
  objectiveNotMet,

  /// Terrain carried the robot without ever setting it down. A level whose
  /// belts feed back into themselves is rejected at load time, so this can
  /// only come from a level under construction — but it must be reported
  /// rather than run forever.
  carriedInLoop,
}

class SimulationStep {
  const SimulationStep({
    required this.command,
    required this.address,
    required this.state,
    this.traversed = const [],
  });

  final RobotCommand command;
  final InstructionAddress address;
  final RobotState state;

  /// See [CommandOutcome.traversed]. The history still records one step per
  /// command -- the cell the robot ends on is the one the player reasons about
  /// -- and this is what it took to get there, for anything that has to draw
  /// the way rather than the destination.
  final List<GridPosition> traversed;
}

class SimulationResult {
  const SimulationResult({
    required this.outcome,
    required this.steps,
    required this.finalState,
  });

  final SimulationOutcome outcome;
  final List<SimulationStep> steps;
  final RobotState finalState;

  bool get completed => outcome == SimulationOutcome.completed;
}

class Simulation {
  const Simulation();

  RobotState initialState(LevelDefinition level) {
    return RobotState(
      position: level.robotStart,
      direction: level.robotDirection,
      carryingParcel: false,
      parcelPosition: level.parcelPosition,
      delivered: false,
    );
  }

  SimulationResult run(LevelDefinition level, RobotProgram program) {
    _validateProgram(level, program);

    var state = initialState(level);
    final steps = <SimulationStep>[];

    for (var mainIndex = 0; mainIndex < program.main.length; mainIndex++) {
      final command = program.main[mainIndex];
      final address = InstructionAddress(
        section: ProgramSection.main,
        index: mainIndex,
      );
      if (command == RobotCommand.procedure1) {
        steps.add(
          SimulationStep(command: command, address: address, state: state),
        );
        for (
          var procedureIndex = 0;
          procedureIndex < program.procedure1.length;
          procedureIndex++
        ) {
          final result = _execute(
            level,
            state,
            program.procedure1[procedureIndex],
            InstructionAddress(
              section: ProgramSection.procedure1,
              index: procedureIndex,
            ),
          );
          state = result.state;
          steps.add(result.step);
          if (result.outcome != null) {
            return SimulationResult(
              outcome: result.outcome!,
              steps: steps,
              finalState: state,
            );
          }
        }
      } else {
        final result = _execute(level, state, command, address);
        state = result.state;
        steps.add(result.step);
        if (result.outcome != null) {
          return SimulationResult(
            outcome: result.outcome!,
            steps: steps,
            finalState: state,
          );
        }
      }
    }

    return SimulationResult(
      outcome: SimulationOutcome.objectiveNotMet,
      steps: steps,
      finalState: state,
    );
  }

  _ExecutionResult _execute(
    LevelDefinition level,
    RobotState state,
    RobotCommand command,
    InstructionAddress address,
  ) {
    final applied = applyCommand(level, state, command);
    return _ExecutionResult(
      state: applied.state,
      step: SimulationStep(
        command: command,
        address: address,
        state: applied.state,
        traversed: applied.traversed,
      ),
      outcome: applied.outcome,
    );
  }

  /// Applies one command and reports the state it produces, plus the outcome
  /// if the run ends there.
  ///
  /// This is public because anything that has to agree with the game about the
  /// rules — the solver above all — must run the rules rather than restate
  /// them. A level proved solvable against a second implementation of movement
  /// would only be proved solvable against that second implementation.
  CommandOutcome applyCommand(
    LevelDefinition level,
    RobotState state,
    RobotCommand command,
  ) {
    SimulationOutcome? outcome;
    var nextState = state;
    var traversed = const <GridPosition>[];

    switch (command) {
      case RobotCommand.forward:
        final next = state.position + state.direction.delta;
        if (!level.contains(next) || level.walls.contains(next)) {
          outcome = SimulationOutcome.blocked;
        } else if (level.balloons.contains(next) && !state.isPopped(next)) {
          // Bumping a balloon is not a failed instruction: it is the
          // instruction working. The balloon bursts, the robot stays where it
          // was, and the program carries on — which it must, or the cell it
          // opened could never be entered.
          nextState = state.copyWith(
            poppedBalloons: {...state.poppedBalloons, next},
          );
        } else {
          final settled = _settle(level, next, state.direction, state);
          if (settled == null) {
            outcome = SimulationOutcome.carriedInLoop;
          } else {
            final burst = settled.popped;
            nextState = state.copyWith(
              position: settled.position,
              direction: settled.direction,
              poppedBalloons: burst == null
                  ? null
                  : {...state.poppedBalloons, burst},
            );
            if (settled.path.length > 1) {
              traversed = settled.path;
            }
          }
        }
      case RobotCommand.left:
        nextState = state.copyWith(direction: state.direction.turnLeft());
      case RobotCommand.right:
        nextState = state.copyWith(direction: state.direction.turnRight());
      case RobotCommand.action:
        if (!state.carryingParcel && state.parcelPosition == state.position) {
          nextState = state.copyWith(carryingParcel: true, clearParcel: true);
        } else if (state.carryingParcel &&
            state.position == level.dockPosition) {
          nextState = state.copyWith(
            carryingParcel: false,
            clearParcel: true,
            delivered: true,
          );
        } else {
          outcome = SimulationOutcome.invalidAction;
        }
      case RobotCommand.procedure1:
        throw const FormatException(
          'Procedure calls cannot appear inside Procedure 1',
        );
    }

    if (nextState.delivered) {
      outcome = SimulationOutcome.completed;
    }
    return CommandOutcome(
      state: nextState,
      outcome: outcome,
      traversed: traversed,
    );
  }

  /// Carries the robot across whatever terrain it just stepped onto, and
  /// returns where it comes to rest. Null means it never did.
  ///
  /// Neither surface turns the robot. Ice keeps its momentum, and a belt moves
  /// it without rotating it: a robot that boards facing east is still facing
  /// east when it is set down, however many corners the belt turned in between
  /// (D-057). A turntable is the exception and the only one: it turns whatever
  /// arrives, and holds it (D-059). Both surfaces stop against a wall or the
  /// board edge rather than failing:
  /// being carried into something is not the player's instruction failing, it
  /// is the terrain running out.
  ///
  /// All of it belongs to the one `forward` that started it. The step history
  /// records the cell the robot ends on, which is the cell the player has to
  /// reason about.
  _Landing? _settle(
    LevelDefinition level,
    GridPosition position,
    Direction direction,
    RobotState state,
  ) {
    // A turntable acts on arrival and then holds the robot: it is a floor, not
    // a thing that carries. Checked before terrain because it can only ever be
    // the cell a movement ends on -- nothing leaves a turntable without another
    // command (D-059).
    final onArrival = level.turntables[position];
    if (onArrival != null) {
      return _Landing(position, onArrival.applyTo(direction), [position]);
    }
    if (!level.hasTerrain) {
      return _Landing(position, direction, [position]);
    }
    // One move per cell is already generous; anything longer is a cycle.
    final limit = level.width * level.height + 1;
    var cell = position;
    var facing = direction;
    final path = <GridPosition>[position];
    for (var moves = 0; moves <= limit; moves++) {
      final Direction carry;
      final spin = moves == 0 ? null : level.turntables[cell];
      if (spin != null) {
        // Carried onto one. The ride ends here and the robot is turned, which
        // is the one way a slide or a belt ride can change a facing.
        return _Landing(cell, spin.applyTo(facing), path);
      }
      if (level.ice.contains(cell)) {
        carry = facing;
      } else {
        final belt = level.conveyors[cell];
        if (belt == null) {
          return _Landing(cell, facing, path);
        }
        // `carry` is where the belt takes it; `facing` is not touched. A run
        // of belt cells is a run of belts, not one bent ribbon, and a thing
        // handed from one to the next does not come out rotated (D-057).
        carry = belt;
      }
      final next = cell + carry.delta;
      if (level.balloons.contains(next) && !state.isPopped(next)) {
        // A balloon is burst by being hit, and a robot that arrives at speed
        // hits it: what it takes is the momentum it picked up getting here,
        // not grip underneath (D-058).
        //
        // What happens next is where the two surfaces part. A belt has hold of
        // the robot and keeps it against the cell it stopped on. Ice has
        // nothing to hold it with, so the bounce is not absorbed: it is thrown
        // back the way it came and slides until it is off the ice.
        if (!level.ice.contains(cell)) {
          return _Landing(cell, facing, path, popped: next);
        }
        var back = cell;
        final away = carry.turnRight().turnRight();
        while (level.ice.contains(back)) {
          final behind = back + away.delta;
          if (!level.contains(behind) || level.walls.contains(behind)) {
            break;
          }
          back = behind;
          path.add(back);
        }
        return _Landing(back, facing, path, popped: next);
      }
      if (!level.contains(next) || level.walls.contains(next)) {
        return _Landing(cell, facing, path);
      }
      cell = next;
      path.add(cell);
    }
    return null;
  }

  void _validateProgram(LevelDefinition level, RobotProgram program) {
    if (program.main.length > level.instructionLimit) {
      throw ArgumentError.value(
        program.main.length,
        'program.main.length',
        'Exceeds the level instructionLimit',
      );
    }
    if (program.procedure1.length > level.procedureSlots) {
      throw ArgumentError.value(
        program.procedure1.length,
        'program.procedure1.length',
        'Exceeds the level procedureSlots',
      );
    }
    if (program.main.any(
      (command) => !level.allowedCommands.contains(command),
    )) {
      throw ArgumentError('The main program contains a disallowed command');
    }
    if (program.procedure1.any(
      (command) =>
          command == RobotCommand.procedure1 ||
          !level.allowedCommands.contains(command),
    )) {
      throw ArgumentError(
        'Procedure 1 contains a disallowed or recursive command',
      );
    }
    if (program.callsProcedure && program.procedure1.isEmpty) {
      throw ArgumentError('Procedure 1 must not be empty when it is called');
    }
  }
}

/// The result of applying one command: the state it produced, and the outcome
/// if the run ends there.
class CommandOutcome {
  const CommandOutcome({
    required this.state,
    required this.outcome,
    this.traversed = const [],
  });

  final RobotState state;
  final SimulationOutcome? outcome;

  /// The cells the robot passed through, in order, when this command moved it
  /// further than one square -- a belt or a sheet of ice carrying it.
  ///
  /// Empty for everything else, including a plain forward: there the end
  /// position is the whole story.
  final List<GridPosition> traversed;
}

class _Landing {
  const _Landing(this.position, this.direction, this.path, {this.popped});

  final GridPosition position;
  final Direction direction;

  /// Every cell the robot passed through on the way here, in order, starting
  /// with the one it stepped onto and ending with [position].
  final List<GridPosition> path;

  /// A balloon burst by being run into on the way, if there was one.
  final GridPosition? popped;
}

class _ExecutionResult {
  const _ExecutionResult({
    required this.state,
    required this.step,
    required this.outcome,
  });

  final RobotState state;
  final SimulationStep step;
  final SimulationOutcome? outcome;
}
