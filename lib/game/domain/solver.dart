import 'command.dart';
import 'level_definition.dart';
import 'program.dart';
import 'robot_state.dart';
import 'simulation.dart';

/// Why a search stopped.
enum SolverStatus {
  /// A shortest program was found.
  solved,

  /// The whole search space was covered and nothing solves the level within
  /// its instruction limit and procedure slots.
  unsolvable,

  /// The node budget ran out first. Nothing is proved either way.
  budgetExceeded,
}

/// What the solver learned about one level.
class SolverReport {
  const SolverReport({
    required this.status,
    required this.program,
    required this.reachable,
    required this.nodes,
  });

  final SolverStatus status;

  /// A shortest program that completes the level, or null.
  final RobotProgram? program;

  /// Whether the robot can deliver the parcel at all, ignoring the instruction
  /// limit and the procedure. A level that is not reachable is broken; a level
  /// that is reachable but not solvable has a limit set too tight.
  final bool reachable;

  final int nodes;

  bool get solved => status == SolverStatus.solved;

  /// The shortest authored command count, which is what `parCommands` means.
  int? get parCommands => program?.authoredCommandCount;
}

/// Finds the shortest program that completes a level.
///
/// The search runs the game's own rules through [Simulation.applyCommand]
/// rather than restating them, so a level this proves solvable is solvable in
/// the game and not merely in the solver.
///
/// Two questions at very different prices:
///
/// * [isReachable] asks whether the robot can deliver the parcel at all. It is
///   a breadth-first search over `(cell, facing, carrying)`, which is small
///   enough to run on every keystroke in a level editor.
/// * [solve] asks whether it can be done within the instruction limit, and the
///   answer is a program. That is a search over program space: iterative
///   deepening on the authored command count, with slots filled lazily as
///   execution reaches them, so branches that never run are never enumerated.
class LevelSolver {
  const LevelSolver({this.nodeBudget = 40000000});

  /// A ceiling on search nodes, so a pathological level cannot hang an editor
  /// or a test. Reaching it reports [SolverStatus.budgetExceeded] rather than
  /// a wrong answer.
  final int nodeBudget;

  static const _simulation = Simulation();

  /// Whether the parcel can be delivered at all, ignoring the slot limit.
  bool isReachable(LevelDefinition level) {
    final start = _simulation.initialState(level);
    final seen = <int>{_reachKey(level, start)};
    final queue = <RobotState>[start];
    final commands = _basicCommands(level);

    for (var head = 0; head < queue.length; head++) {
      final state = queue[head];
      for (final command in commands) {
        final applied = _simulation.applyCommand(level, state, command);
        if (applied.outcome == SimulationOutcome.completed) {
          return true;
        }
        if (applied.outcome != null) {
          continue;
        }
        if (seen.add(_reachKey(level, applied.state))) {
          queue.add(applied.state);
        }
      }
    }
    return false;
  }

  /// The shortest program that completes [level], or a report saying why there
  /// is none.
  SolverReport solve(LevelDefinition level) {
    final reachable = isReachable(level);
    if (!reachable) {
      return SolverReport(
        status: SolverStatus.unsolvable,
        program: null,
        reachable: false,
        nodes: 0,
      );
    }

    final search = _Search(level, nodeBudget);
    final maxTotal = level.instructionLimit + level.procedureSlots;
    for (var total = 1; total <= maxTotal; total++) {
      for (
        var procLength = 0;
        procLength <= level.procedureSlots;
        procLength++
      ) {
        final mainLength = total - procLength;
        if (mainLength < 1 || mainLength > level.instructionLimit) {
          continue;
        }
        if (procLength > 0 && !search.canCallProcedure) {
          continue;
        }
        final found = search.run(mainLength, procLength);
        if (found != null) {
          // Belt and braces: the search executes the same rules, but a program
          // that is reported as a solution is also run through the plain
          // simulator before it is believed.
          final outcome = _simulation.run(level, found).outcome;
          if (outcome != SimulationOutcome.completed) {
            throw StateError(
              'Solver returned a program the simulation does not accept for '
              '${level.id}',
            );
          }
          return SolverReport(
            status: SolverStatus.solved,
            program: found,
            reachable: true,
            nodes: search.nodes,
          );
        }
        if (search.nodes >= nodeBudget) {
          return SolverReport(
            status: SolverStatus.budgetExceeded,
            program: null,
            reachable: true,
            nodes: search.nodes,
          );
        }
      }
    }
    return SolverReport(
      status: SolverStatus.unsolvable,
      program: null,
      reachable: true,
      nodes: search.nodes,
    );
  }

  static List<RobotCommand> _basicCommands(LevelDefinition level) {
    return [
      for (final command in RobotCommand.values)
        if (command != RobotCommand.procedure1 &&
            level.allowedCommands.contains(command))
          command,
    ];
  }

  static int _reachKey(LevelDefinition level, RobotState state) {
    final cell = state.position.y * level.width + state.position.x;
    final robot =
        (cell * 4 + state.direction.index) * 2 + (state.carryingParcel ? 1 : 0);
    return robot + _damageKey(level, state) * level.width * level.height * 8;
  }

  /// Which balloons are burst, as one integer over the level's balloons in
  /// their fixed order. Two searches that differ only in what is still
  /// standing are different searches, so this has to be in the key.
  static int _damageKey(LevelDefinition level, RobotState state) {
    if (level.balloons.isEmpty) {
      return 0;
    }
    var key = 0;
    for (final cell in level.orderedBalloons) {
      key = key * 2 + (state.isPopped(cell) ? 1 : 0);
    }
    return key;
  }
}

/// One iterative-deepening pass, reused across program shapes so the command
/// lists and the transposition table are allocated once.
class _Search {
  _Search(this.level, this.nodeBudget)
    : basic = LevelSolver._basicCommands(level),
      canCallProcedure =
          level.procedureSlots > 0 &&
          level.allowedCommands.contains(RobotCommand.procedure1);

  final LevelDefinition level;
  final int nodeBudget;
  final List<RobotCommand> basic;
  final bool canCallProcedure;

  /// How many distinct board states there are: each balloon is either whole
  /// or burst.
  late final int _damageSpace = 1 << level.balloons.length;

  int nodes = 0;

  late List<RobotCommand?> _main;
  late List<RobotCommand?> _procedure;
  late int _mainLength;
  late int _procedureLength;
  late Set<int> _seen;
  var _calledProcedure = false;

  /// Searches for a program with exactly [mainLength] main slots and
  /// [procedureLength] procedure slots. Returns null if there is none.
  RobotProgram? run(int mainLength, int procedureLength) {
    _mainLength = mainLength;
    _procedureLength = procedureLength;
    _main = <RobotCommand?>[];
    _procedure = List<RobotCommand?>.filled(procedureLength, null);
    _seen = <int>{};
    _calledProcedure = false;
    return _main0();
  }

  RobotProgram? _main0() {
    return _stepMain(Simulation().initialState(level), 0, null);
  }

  /// About to fill and execute main slot [index].
  RobotProgram? _stepMain(RobotState state, int index, RobotCommand? previous) {
    if (index >= _mainLength) {
      return null;
    }
    if (++nodes > nodeBudget) {
      return null;
    }
    if (!_seen.add(_key(state, index, previous))) {
      return null;
    }

    for (final command in basic) {
      if (_redundant(_main, index, command)) {
        continue;
      }
      final applied = LevelSolver._simulation.applyCommand(
        level,
        state,
        command,
      );
      if (applied.outcome == SimulationOutcome.completed) {
        _main.add(command);
        final program = _programIfWellShaped();
        _main.removeLast();
        if (program != null) {
          return program;
        }
        continue;
      }
      if (applied.outcome != null) {
        continue;
      }
      _main.add(command);
      final found = _stepMain(applied.state, index + 1, command);
      if (found != null) {
        return found;
      }
      _main.removeLast();
    }

    if (canCallProcedure && _procedureLength > 0) {
      _main.add(RobotCommand.procedure1);
      final wasCalled = _calledProcedure;
      _calledProcedure = true;
      final found = _stepProcedure(state, 0, index, null);
      if (found != null) {
        return found;
      }
      _calledProcedure = wasCalled;
      _main.removeLast();
    }
    return null;
  }

  /// About to execute procedure slot [index]; when the body ends, execution
  /// returns to main slot [returnIndex] + 1.
  RobotProgram? _stepProcedure(
    RobotState state,
    int index,
    int returnIndex,
    RobotCommand? previous,
  ) {
    if (index >= _procedureLength) {
      return _stepMain(state, returnIndex + 1, RobotCommand.procedure1);
    }
    if (++nodes > nodeBudget) {
      return null;
    }

    final assigned = _procedure[index];
    if (assigned != null) {
      final applied = LevelSolver._simulation.applyCommand(
        level,
        state,
        assigned,
      );
      if (applied.outcome == SimulationOutcome.completed) {
        return _programIfWellShaped();
      }
      if (applied.outcome != null) {
        return null;
      }
      return _stepProcedure(applied.state, index + 1, returnIndex, assigned);
    }

    for (final command in basic) {
      if (_redundant(_procedure, index, command)) {
        continue;
      }
      final applied = LevelSolver._simulation.applyCommand(
        level,
        state,
        command,
      );
      _procedure[index] = command;
      if (applied.outcome == SimulationOutcome.completed) {
        final program = _programIfWellShaped();
        if (program != null) {
          return program;
        }
      } else if (applied.outcome == null) {
        final found = _stepProcedure(
          applied.state,
          index + 1,
          returnIndex,
          command,
        );
        if (found != null) {
          return found;
        }
      }
      _procedure[index] = null;
    }
    return null;
  }

  /// A delivery has just happened. Accept the program only if it is the shape
  /// this pass is looking for: a pass that reserved procedure slots and never
  /// called the procedure describes a program a shorter pass already covered.
  RobotProgram? _programIfWellShaped() {
    if (_procedureLength > 0 && !_calledProcedure) {
      return null;
    }
    final body = <RobotCommand>[];
    for (final command in _procedure) {
      if (command == null) {
        break;
      }
      body.add(command);
    }
    return RobotProgram(
      main: <RobotCommand>[for (final command in _main) command!],
      procedure1: body,
    );
  }

  /// Two authored commands that cancel out, or a third identical turn, always
  /// have a shorter equivalent within the same section, so a minimal program
  /// never contains them.
  ///
  /// This is checked on authored adjacency, never on execution order. Deleting
  /// an adjacent cancelling pair from one section leaves every later state
  /// untouched, which is what makes the shorter program equivalent; two
  /// commands that merely happen to run back to back across a procedure
  /// boundary have no such shorter form.
  bool _redundant(
    List<RobotCommand?> section,
    int index,
    RobotCommand command,
  ) {
    if (index == 0) {
      return false;
    }
    final previous = section[index - 1];
    if (previous == null) {
      return false;
    }
    if (previous == RobotCommand.left && command == RobotCommand.right) {
      return true;
    }
    if (previous == RobotCommand.right && command == RobotCommand.left) {
      return true;
    }
    if (command != RobotCommand.left && command != RobotCommand.right) {
      return false;
    }
    // Three identical turns are one turn the other way.
    return index >= 2 && previous == command && section[index - 2] == command;
  }

  int _key(RobotState state, int index, RobotCommand? previous) {
    final cell = state.position.y * level.width + state.position.x;
    var key =
        (cell * 4 + state.direction.index) * 2 + (state.carryingParcel ? 1 : 0);
    key = key * _damageSpace + LevelSolver._damageKey(level, state);
    key = key * (_mainLength + 1) + index;
    key = key * 6 + (previous?.index ?? 5);
    for (final command in _procedure) {
      key = key * 6 + (command?.index ?? 5);
    }
    return key;
  }
}
