import 'package:flutter/foundation.dart';

import '../domain/command.dart';
import '../domain/direction.dart';
import '../domain/grid_position.dart';
import '../domain/level_definition.dart';
import '../domain/program.dart';
import '../domain/robot_state.dart';
import '../domain/simulation.dart';

/// What the console is doing, for the screen to put into words.
enum SessionStatus {
  demonstrating,
  running,
  stopped,
  needsProcedure,
  pausedOnStep,
  delivered,
  blocked,
  invalidAction,
  objectiveNotMet,
  carriedInLoop,
  empty,
  ready,
}

/// Playback speeds offered by the debugger controls.
enum PlaybackSpeed {
  slow(1.75, '0.5×'),
  normal(1, '1×'),
  fast(0.5, '2×');

  const PlaybackSpeed(this.stepFactor, this.shortLabel);

  /// Multiplier applied to the base step duration. Larger is slower.
  final double stepFactor;

  /// The multiplier as printed on the key. A number, so it needs no
  /// translation; the word for the speed is the screen's to supply.
  final String shortLabel;

  PlaybackSpeed get next =>
      PlaybackSpeed.values[(index + 1) % PlaybackSpeed.values.length];
}

/// Presentation-layer driver for one level.
///
/// The deterministic result of a program is computed once by [Simulation] and
/// then replayed. Playback position, speed and cancellation only affect what the
/// player sees; they never change the simulated outcome.
class GameSession extends ChangeNotifier {
  GameSession({
    required this.level,
    this.stepDelay = const Duration(milliseconds: 340),
    Simulation simulation = const Simulation(),
  }) : _simulation = simulation {
    visibleState = _simulation.initialState(level);
  }

  final LevelDefinition level;

  /// Base duration of one instruction at [PlaybackSpeed.normal].
  final Duration stepDelay;
  final Simulation _simulation;
  final List<RobotCommand> _mainCommands = [];
  final List<RobotCommand> _procedureCommands = [];

  late RobotState visibleState;
  SimulationOutcome? outcome;
  bool isRunning = false;
  bool wasStopped = false;
  InstructionAddress? activeInstruction;
  InstructionAddress? failedInstruction;
  PlaybackSpeed speed = PlaybackSpeed.normal;

  /// Deterministic step history of the prepared run, if one exists.
  SimulationResult? _playback;

  /// Index of the last applied step, or -1 at the start of the program.
  int _cursor = -1;

  int _playbackSerial = 0;
  int _boardResetSerial = 0;

  int _runGeneration = 0;
  int _demoGeneration = 0;
  bool _disposed = false;

  /// True from the moment the demonstration starts filling the strip until it
  /// has cleared it again.
  bool isDemoPlaying = false;

  /// The key the demonstration is holding down, so the console can show it
  /// pressed. Without this the chips appear from nowhere and the demo teaches
  /// that programs write themselves.
  RobotCommand? demoPressing;

  RobotProgram get program =>
      RobotProgram(main: _mainCommands, procedure1: _procedureCommands);

  Duration get stepDuration => stepDelay * speed.stepFactor;

  /// Increments whenever [visibleState] moved because playback advanced or
  /// rewound. Presentation code animates towards the new state on a change.
  int get playbackSerial => _playbackSerial;

  /// Increments whenever the board jumped back to its authored start because
  /// the program was edited or cleared. Presentation code snaps instead of
  /// animating on a change.
  int get boardResetSerial => _boardResetSerial;

  int get authoredCommandCount =>
      _mainCommands.length + _procedureCommands.length;

  bool get canRun =>
      !_disposed && !isRunning && !isDemoPlaying && _hasRunnableProgram;

  bool get canEdit => !_disposed && !isRunning && !isDemoPlaying;

  /// True while a prepared run is paused part-way through.
  bool get isPaused => !isRunning && _playback != null && _cursor >= 0;

  bool get canStepForward =>
      !_disposed &&
      !isRunning &&
      (_playback == null
          ? _hasRunnableProgram
          : _cursor + 1 < _playback!.steps.length);

  bool get canStepBack => !_disposed && !isRunning && _cursor >= 0;

  /// Number of executed steps, and how many the prepared run contains.
  int get executedStepCount => _cursor + 1;
  int get totalStepCount => _playback?.steps.length ?? 0;

  /// Cells the robot has occupied so far in the prepared playback, oldest
  /// first. Presentation code draws this as the route already taken.
  List<GridPosition> get visitedPath {
    final path = <GridPosition>[level.robotStart];
    final playback = _playback;
    if (playback == null) {
      return path;
    }
    for (var index = 0; index <= _cursor; index++) {
      final step = playback.steps[index];
      // A belt or a sheet of ice carries the robot several cells inside one
      // command, and the step records only where it came to rest. Joining those
      // two points drew a straight line across the board -- through cells the
      // robot never entered, and cutting the corner where a belt turned one.
      for (final position
          in step.traversed.isEmpty ? [step.state.position] : step.traversed) {
        if (position != path.last) {
          path.add(position);
        }
      }
    }
    return path;
  }

  /// Completed quarter turns of each turntable's circular insert.
  ///
  /// This is derived from the replay cursor rather than stored separately, so
  /// step-back, reset and a fresh run restore the exact visual state without a
  /// second mutable history. A turntable acts only when a forward step finishes
  /// on it; left subtracts a quarter and right adds one.
  Map<GridPosition, int> get turntableQuarterTurns {
    final playback = _playback;
    if (playback == null || _cursor < 0) return const {};

    final turns = <GridPosition, int>{};
    var before = _simulation.initialState(level);
    for (var index = 0; index <= _cursor; index++) {
      final step = playback.steps[index];
      final arrived =
          step.command == RobotCommand.forward &&
          step.state.position != before.position;
      if (arrived) {
        final sense = level.turntables[step.state.position];
        if (sense != null) {
          final delta = sense == TurnSense.left ? -1 : 1;
          final previous = turns[step.state.position] ?? 0;
          turns[step.state.position] = ((previous + delta) % 4 + 4) % 4;
        }
      }
      before = step.state;
    }
    return Map.unmodifiable(turns);
  }

  /// The cells step [index] carried the robot through, oldest first, or empty
  /// when it moved one square or none.
  ///
  /// For drawing the move rather than its result: the board interpolates the
  /// robot between two poses, and between the two ends of a belt ride that is a
  /// diagonal across squares the robot was never on.
  ///
  /// By index rather than "the current one" because rewinding undoes the step
  /// after the cursor, not the one under it, and the caller is the only one
  /// that knows which way it just went.
  List<GridPosition> traversedAt(int index) {
    final playback = _playback;
    if (playback == null || index < 0 || index >= playback.steps.length) {
      return const [];
    }
    return playback.steps[index].traversed;
  }

  /// The command currently highlighted in the editor, if any.
  RobotCommand? get activeCommand {
    final address = activeInstruction;
    if (address == null) {
      return null;
    }
    final commands = _commandsFor(address.section);
    if (address.index < 0 || address.index >= commands.length) {
      return null;
    }
    return commands[address.index];
  }

  bool get _hasRunnableProgram =>
      _mainCommands.isNotEmpty &&
      (!_mainCommands.contains(RobotCommand.procedure1) ||
          _procedureCommands.isNotEmpty);

  List<RobotCommand> commandsFor(ProgramSection section) {
    return List.unmodifiable(_commandsFor(section));
  }

  Set<RobotCommand> availableCommandsFor(ProgramSection section) {
    return Set.unmodifiable(
      level.allowedCommands.where(
        (command) =>
            section == ProgramSection.main ||
            command != RobotCommand.procedure1,
      ),
    );
  }

  int limitFor(ProgramSection section) => switch (section) {
    ProgramSection.main => level.instructionLimit,
    ProgramSection.procedure1 => level.procedureSlots,
  };

  int usedSlots(ProgramSection section) => _commandsFor(section).length;

  bool canAddCommand(ProgramSection section, RobotCommand command) {
    return canEdit &&
        _isAllowed(section, command) &&
        _commandsFor(section).length < limitFor(section);
  }

  void setSpeed(PlaybackSpeed value) {
    if (_disposed || speed == value) {
      return;
    }
    speed = value;
    notifyListeners();
  }

  void addCommand(ProgramSection section, RobotCommand command) {
    if (!canAddCommand(section, command)) {
      return;
    }
    // While the coach is up the console offers nothing else, so anything
    // arriving here is either the asked-for command or a test reaching past
    // the widget. Refusing the second keeps the sequence the only way through.
    if (isCoaching && command != coachCommand) {
      return;
    }
    _resetPreview();
    _commandsFor(section).add(command);
    notifyListeners();
  }

  void insertCommand(ProgramSection section, int index, RobotCommand command) {
    final commands = _commandsFor(section);
    if (!canAddCommand(section, command) ||
        index < 0 ||
        index > commands.length) {
      return;
    }
    _resetPreview();
    commands.insert(index, command);
    notifyListeners();
  }

  void replaceCommand(ProgramSection section, int index, RobotCommand command) {
    final commands = _commandsFor(section);
    if (!canEdit ||
        !_isAllowed(section, command) ||
        index < 0 ||
        index >= commands.length) {
      return;
    }
    _resetPreview();
    commands[index] = command;
    notifyListeners();
  }

  void removeCommandAt(ProgramSection section, int index) {
    final commands = _commandsFor(section);
    if (!canEdit || index < 0 || index >= commands.length) {
      return;
    }
    _resetPreview();
    commands.removeAt(index);
    notifyListeners();
  }

  void removeLastCommand(ProgramSection section) {
    final commands = _commandsFor(section);
    if (commands.isEmpty) {
      return;
    }
    removeCommandAt(section, commands.length - 1);
  }

  void clearCommands(ProgramSection section) {
    if (!canEdit) {
      return;
    }
    _commandsFor(section).clear();
    resetBoard();
  }

  void resetBoard() {
    if (!canEdit) {
      return;
    }
    _resetPreview();
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // The guided first level (D-066).
  //
  // The same authored `demo` array, taught the other way round: instead of
  // the game pressing the keys while the player watches, the player presses
  // them and everything else is held shut until they do.
  //
  // There is deliberately no step counter here. The step *is* the length of
  // the program: the coach only ever allows the one command the sequence wants
  // next, so what the player has entered and how far they have got are the
  // same fact. A separate index would be a second copy of it, and the two
  // would come apart the first time somebody cleared the strip.
  // ---------------------------------------------------------------------

  /// Whether this screen is teaching. Set once by the screen, from progress.
  bool coaching = false;

  bool get isCoaching =>
      coaching && !_disposed && !isRunning && level.demo.isNotEmpty;

  /// The one command the player is being asked for, or null when the program
  /// is complete and the ask is Run.
  RobotCommand? get coachCommand {
    if (!isCoaching || _mainCommands.length >= level.demo.length) {
      return null;
    }
    return level.demo[_mainCommands.length];
  }

  /// True when every command is placed and the remaining step is to run it.
  bool get coachWantsRun =>
      isCoaching && _mainCommands.length == level.demo.length;

  /// Stop teaching. The lesson is over the moment the program runs, whatever
  /// it does: a player who has pressed Run has been shown the whole loop, and
  /// being led by the hand through a second attempt would be nagging.
  void endCoaching() {
    if (!coaching) {
      return;
    }
    coaching = false;
    notifyListeners();
  }

  /// How long a demonstrated key stays down, and the gap before the next one.
  ///
  /// Slower than a person types on purpose: the point is not to be efficient
  /// but to let one key, one chip and their order register separately.
  static const Duration demoKeyDown = Duration(milliseconds: 180);
  static const Duration demoKeyGap = Duration(milliseconds: 240);

  /// The beat between the last chip landing and the program starting, and
  /// between the delivery and the strip clearing.
  static const Duration demoBeforeRun = Duration(milliseconds: 550);
  static const Duration demoAfterRun = Duration(milliseconds: 1300);

  bool get canPlayDemo =>
      !_disposed &&
      !isDemoPlaying &&
      !isRunning &&
      level.demo.isNotEmpty &&
      _mainCommands.isEmpty &&
      _procedureCommands.isEmpty;

  /// Shows the player the level being solved, then puts it back.
  ///
  /// Keys go down one at a time and chips land under them, the program runs,
  /// the delivery is held long enough to be seen, and then everything returns
  /// to the authored start so the player finds an empty strip and a first
  /// move of their own. Nothing here is written to progress and nothing
  /// survives it: a demonstration that left its own answer in the strip would
  /// hand the level over instead of teaching it.
  Future<void> playDemo() async {
    if (!canPlayDemo) {
      return;
    }
    final generation = ++_demoGeneration;
    isDemoPlaying = true;
    _resetPreview();
    notifyListeners();

    for (final command in level.demo) {
      demoPressing = command;
      notifyListeners();
      await Future<void>.delayed(demoKeyDown);
      if (_isDemoCancelled(generation)) return;

      demoPressing = null;
      _mainCommands.add(command);
      notifyListeners();
      await Future<void>.delayed(demoKeyGap);
      if (_isDemoCancelled(generation)) return;
    }

    await Future<void>.delayed(demoBeforeRun);
    if (_isDemoCancelled(generation)) return;

    await _play();
    if (_isDemoCancelled(generation)) return;

    await Future<void>.delayed(demoAfterRun);
    if (_isDemoCancelled(generation)) return;

    _finishDemo();
  }

  /// Hands the level back to the player mid-demonstration.
  ///
  /// Any touch calls this. Someone who has already understood should not have
  /// to sit through the lesson, and someone who reaches for a key should get
  /// the key rather than a locked console.
  void cancelDemo() {
    if (!isDemoPlaying) {
      return;
    }
    _demoGeneration++;
    // Also stops a playback loop that may be mid-flight inside the demo.
    _runGeneration++;
    isRunning = false;
    _finishDemo();
  }

  /// Clears the demonstration away and unlocks the console.
  void _finishDemo() {
    isDemoPlaying = false;
    demoPressing = null;
    _mainCommands.clear();
    _procedureCommands.clear();
    _resetPreview();
    notifyListeners();
  }

  bool _isDemoCancelled(int generation) {
    return _disposed || generation != _demoGeneration;
  }

  /// Plays the program from the current position to its end or to a failure.
  ///
  /// Returns the deterministic outcome, or `null` when playback was cancelled
  /// by [stop] or by disposal.
  Future<SimulationOutcome?> run() async {
    if (!canRun) {
      return null;
    }
    return _play();
  }

  /// The playback loop itself, with no gate on it.
  ///
  /// Split out because the demonstration has to run a program at a moment when
  /// [canRun] is deliberately false — the controls are locked precisely
  /// because the game, not the player, is driving.
  Future<SimulationOutcome?> _play() async {
    final runGeneration = ++_runGeneration;
    final resetBefore = _boardResetSerial;
    final playback = _preparePlayback();
    if (_cursor + 1 >= playback.steps.length) {
      _rewindToStart();
    }
    isRunning = true;
    wasStopped = false;
    failedInstruction = null;
    outcome = null;
    if (_boardResetSerial != resetBefore) {
      // Publish the jump back to the authored start on its own, so a listener
      // can snap to it before the first instruction asks to be animated.
      notifyListeners();
    }

    while (_cursor + 1 < playback.steps.length) {
      // The step is published first so the board can animate towards it while
      // the highlighted instruction is on screen for the whole step window.
      _applyStep(_cursor + 1, playback);
      notifyListeners();
      await Future<void>.delayed(stepDuration);
      if (_isCancelled(runGeneration)) {
        return null;
      }
    }

    isRunning = false;
    _publishOutcome(playback);
    notifyListeners();
    return playback.outcome;
  }

  /// Advances playback by exactly one instruction and pauses.
  void stepForward() {
    if (!canStepForward) {
      return;
    }
    final resetBefore = _boardResetSerial;
    final playback = _preparePlayback();
    if (_cursor + 1 >= playback.steps.length) {
      return;
    }
    wasStopped = false;
    if (_boardResetSerial != resetBefore) {
      notifyListeners();
    }
    _applyStep(_cursor + 1, playback);
    // Published while the instruction is still the active one, so a listener
    // sees which command produced this step before the verdict clears it.
    notifyListeners();
    if (_cursor + 1 == playback.steps.length) {
      _publishOutcome(playback);
      notifyListeners();
    }
  }

  /// Rewinds playback by one instruction using the recorded step history.
  void stepBack() {
    if (!canStepBack) {
      return;
    }
    final playback = _playback;
    if (playback == null) {
      return;
    }
    _cursor--;
    outcome = null;
    failedInstruction = null;
    wasStopped = false;
    if (_cursor < 0) {
      visibleState = _simulation.initialState(level);
      activeInstruction = null;
    } else {
      final step = playback.steps[_cursor];
      visibleState = step.state;
      activeInstruction = step.address;
    }
    _playbackSerial++;
    notifyListeners();
  }

  void stop() {
    if (_disposed || !isRunning) {
      return;
    }
    _runGeneration++;
    isRunning = false;
    final playback = _playback;
    if (playback != null && _cursor + 1 >= playback.steps.length) {
      // The last instruction has already executed and is only being held on
      // screen. Stopping there must not discard a delivery the player watched.
      wasStopped = false;
      _publishOutcome(playback);
    } else {
      wasStopped = true;
      failedInstruction = null;
      outcome = null;
    }
    notifyListeners();
  }

  /// What the console has to say, as a fact rather than as a sentence.
  ///
  /// The words used to live here. They cannot: this class is reached from
  /// tests and tools that have no `BuildContext`, and the game now speaks ten
  /// languages, so the sentence is the screen's business and the state is
  /// this one's.
  SessionStatus get status {
    if (isDemoPlaying) {
      return SessionStatus.demonstrating;
    }
    if (isRunning) {
      return SessionStatus.running;
    }
    if (wasStopped) {
      return SessionStatus.stopped;
    }
    if (_mainCommands.contains(RobotCommand.procedure1) &&
        _procedureCommands.isEmpty) {
      return SessionStatus.needsProcedure;
    }
    if (outcome == null && isPaused) {
      return SessionStatus.pausedOnStep;
    }
    return switch (outcome) {
      SimulationOutcome.completed => SessionStatus.delivered,
      SimulationOutcome.blocked => SessionStatus.blocked,
      SimulationOutcome.invalidAction => SessionStatus.invalidAction,
      SimulationOutcome.objectiveNotMet => SessionStatus.objectiveNotMet,
      SimulationOutcome.carriedInLoop => SessionStatus.carriedInLoop,
      null => _mainCommands.isEmpty ? SessionStatus.empty : SessionStatus.ready,
    };
  }

  String get parcelStatusText {
    if (visibleState.delivered) {
      return 'Parcel delivered.';
    }
    if (visibleState.carryingParcel) {
      return 'Robot is carrying the parcel.';
    }
    if (visibleState.parcelPosition == visibleState.position) {
      return 'Parcel under robot — not picked up yet.';
    }
    return 'Parcel is waiting on the board.';
  }

  @override
  void dispose() {
    _disposed = true;
    _runGeneration++;
    _demoGeneration++;
    super.dispose();
  }

  SimulationResult _preparePlayback() {
    final existing = _playback;
    if (existing != null) {
      return existing;
    }
    final result = _simulation.run(level, program);
    _playback = result;
    _rewindToStart();
    return result;
  }

  void _rewindToStart() {
    _cursor = -1;
    visibleState = _simulation.initialState(level);
    activeInstruction = null;
    _boardResetSerial++;
  }

  void _applyStep(int index, SimulationResult playback) {
    _cursor = index;
    final step = playback.steps[index];
    activeInstruction = step.address;
    visibleState = step.state;
    _playbackSerial++;
  }

  void _publishOutcome(SimulationResult playback) {
    outcome = playback.outcome;
    activeInstruction = null;
    failedInstruction = switch (playback.outcome) {
      SimulationOutcome.blocked ||
      SimulationOutcome.invalidAction ||
      SimulationOutcome.carriedInLoop =>
        playback.steps.isEmpty ? null : playback.steps.last.address,
      SimulationOutcome.completed || SimulationOutcome.objectiveNotMet => null,
    };
  }

  List<RobotCommand> _commandsFor(ProgramSection section) => switch (section) {
    ProgramSection.main => _mainCommands,
    ProgramSection.procedure1 => _procedureCommands,
  };

  bool _isAllowed(ProgramSection section, RobotCommand command) {
    return level.allowedCommands.contains(command) &&
        (section == ProgramSection.main || command != RobotCommand.procedure1);
  }

  bool _isCancelled(int runGeneration) {
    return _disposed || runGeneration != _runGeneration;
  }

  void _resetPreview() {
    _playback = null;
    _cursor = -1;
    visibleState = _simulation.initialState(level);
    _boardResetSerial++;
    outcome = null;
    wasStopped = false;
    activeInstruction = null;
    failedInstruction = null;
  }
}
