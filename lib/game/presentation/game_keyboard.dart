import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../application/game_session.dart';
import '../domain/command.dart';
import '../domain/program.dart';
import '../domain/simulation.dart';

/// When the console's controls are live, for the controls and for the keys.
///
/// One rule for the pad and one for the keyboard would be two rules, and the
/// first time they disagreed the keyboard would press a key the screen shows
/// greyed -- in the guided first level, a key the lesson has not asked for
/// (D-066). So the screen draws its controls from these, and [GameKeyboard]
/// presses them through these (D-069).
abstract final class ConsoleRules {
  /// Whether [command]'s key on the pad is live, writing into [section].
  ///
  /// While the coach is up, exactly one key is live and it is the one the
  /// arrow points at. That is the opposite of what the demonstration did, and
  /// deliberately so: D-060 kept the keys lit because the *game* was pressing
  /// them and a dead-looking key would have taught that the keys are dead.
  /// Here the player is pressing, and the thing to teach is which one.
  static bool commandLive(
    GameSession session,
    ProgramSection section,
    RobotCommand command, {
    required bool recording,
  }) =>
      !recording &&
      !session.isDemoPlaying &&
      session.availableCommandsFor(section).contains(command) &&
      session.canAddCommand(section, command) &&
      (!session.isCoaching || session.coachCommand == command);

  /// What the run bar's blue key does while it is Run, Resume, Run again or
  /// Stop, or null when it is none of those live. Null too once the level is
  /// delivered and the key is Next or Done, which the keyboard never presses.
  static VoidCallback? runOrStop(
    GameSession session, {
    required bool recording,
  }) {
    if (session.isRunning) {
      return session.stop;
    }
    if (session.outcome == SimulationOutcome.completed ||
        recording ||
        !session.canRun) {
      return null;
    }
    return () {
      // Pressing Run is where the lesson ends, whatever the program does. A
      // player who has been through the whole loop once does not need leading
      // through a second attempt, and a failed first run is a thing to fix
      // rather than a lesson to repeat.
      session.endCoaching();
      session.run();
    };
  }

  /// Whether Clear is live, which is also when Backspace is.
  static bool canClear(
    GameSession session,
    ProgramSection section, {
    required bool recording,
  }) => session.canEdit && !recording && session.usedSlots(section) > 0;
}

/// Add a command to the row being edited, as its key on the pad does.
class AddCommandIntent extends Intent {
  const AddCommandIntent(this.command);

  final RobotCommand command;
}

/// Press the run bar's blue key while it is Run, Resume, Run again or Stop.
class RunOrStopIntent extends Intent {
  const RunOrStopIntent();
}

/// Take the last command off the row being edited.
class DeleteLastIntent extends Intent {
  const DeleteLastIntent();
}

/// Step the prepared run one instruction back or forward.
class StepIntent extends Intent {
  const StepIntent({required this.forward});

  final bool forward;
}

/// The header's back arrow.
///
/// Its own intent rather than the platform's [DismissIntent], which Esc
/// already means: the scaffold answers that one first, to close a drawer, and
/// with no drawer the answer is "not now", which ends the search there.
class BackToListIntent extends Intent {
  const BackToListIntent();
}

/// The game screen's keys (D-069), and where the keyboard goes when the key it
/// is on goes grey or goes away.
///
/// The map is chosen so none of it is something a browser keeps for itself --
/// no Ctrl or Alt combination, no function key, nothing that reloads, closes,
/// finds or navigates -- and so Space and Enter are left alone: those press
/// whatever has focus, and a game that took them would press Run while the
/// player was on a slot.
///
/// The arrows are the robot's own moves: up is Forward, left and right turn
/// that way, and down is the one that reaches the floor, Pick / Drop. They are
/// the robot's left and right rather than the screen's, so they do not mirror
/// in Urdu and Arabic. The rest are matched by the character typed, so a
/// layout that needs Shift for a digit or a full stop still reaches them.
class GameKeyboard extends StatefulWidget {
  const GameKeyboard({
    required this.session,
    required this.section,
    required this.recording,
    required this.consoleKey,
    required this.child,
    super.key,
  });

  final GameSession session;

  /// The row the pad writes into.
  final ProgramSection section;

  /// Whether the delivery is being saved, which holds the console still.
  final bool recording;

  /// The console, to tell a control in it from one above it.
  final GlobalKey consoleKey;

  final Widget child;

  static final Map<ShortcutActivator, Intent> shortcuts = {
    const SingleActivator(LogicalKeyboardKey.arrowUp): const AddCommandIntent(
      RobotCommand.forward,
    ),
    const SingleActivator(LogicalKeyboardKey.arrowLeft): const AddCommandIntent(
      RobotCommand.left,
    ),
    const SingleActivator(LogicalKeyboardKey.arrowRight):
        const AddCommandIntent(RobotCommand.right),
    const SingleActivator(LogicalKeyboardKey.arrowDown): const AddCommandIntent(
      RobotCommand.action,
    ),
    const CharacterActivator('1'): const AddCommandIntent(
      RobotCommand.procedure1,
    ),
    // Not on the key's auto-repeat, R or Esc: R toggles, so a press held past
    // the repeat delay would run and stop the program in turns and leave it
    // in whichever state the release caught. The rest repeat, as typing does.
    const SingleActivator(LogicalKeyboardKey.keyR, includeRepeats: false):
        const RunOrStopIntent(),
    const SingleActivator(LogicalKeyboardKey.backspace):
        const DeleteLastIntent(),
    const SingleActivator(LogicalKeyboardKey.delete): const DeleteLastIntent(),
    const CharacterActivator(','): const StepIntent(forward: false),
    const CharacterActivator('.'): const StepIntent(forward: true),
    const SingleActivator(LogicalKeyboardKey.escape, includeRepeats: false):
        const BackToListIntent(),
  };

  /// The focus of [command]'s key on the pad, or null outside a game screen.
  static FocusNode? commandNode(BuildContext context, RobotCommand command) =>
      context
          .dependOnInheritedWidgetOfExactType<_KeyboardScope>()
          ?.state
          ._commandNodes[command];

  /// The focus of the run bar's blue key, or null outside a game screen.
  static FocusNode? actionNode(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_KeyboardScope>()
      ?.state
      ._actionNode;

  @override
  State<GameKeyboard> createState() => _GameKeyboardState();
}

class _GameKeyboardState extends State<GameKeyboard> {
  /// Holds the keyboard for the screen when no control has it, so the keys
  /// work from the moment the level opens. Never a Tab stop.
  final _screen = FocusNode(debugLabel: 'game screen', skipTraversal: true);

  /// The pad's keys and the blue key: the ones focus is handed to.
  final _commandNodes = {
    for (final command in RobotCommand.values)
      command: FocusNode(debugLabel: 'command ${command.name}'),
  };
  final _actionNode = FocusNode(debugLabel: 'run bar action');

  /// The control in the console the keyboard was last on, while it is there.
  FocusNode? _consoleFocus;

  /// Where Flutter put the keyboard when the blue key went grey under it with
  /// nothing live to hand it to, which is while a delivery is being saved:
  /// Next or Done is greyed and so is the whole pad. The key is given the
  /// keyboard back when the save is done, unless the player has moved it on
  /// from here or used the pointer in the meantime.
  FocusNode? _actionFocusOwedAt;

  GameSession get _session => widget.session;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_onFocusMoved);
  }

  @override
  void didUpdateWidget(GameKeyboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.recording &&
        !widget.recording &&
        _actionFocusOwedAt != null) {
      // After the frame, once the key has been built live again.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final owedAt = _actionFocusOwedAt;
        _actionFocusOwedAt = null;
        if (mounted &&
            owedAt != null &&
            FocusManager.instance.primaryFocus == owedAt &&
            _live(_actionNode) != null) {
          _actionNode.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_onFocusMoved);
    _screen.dispose();
    for (final node in _commandNodes.values) {
      node.dispose();
    }
    _actionNode.dispose();
    super.dispose();
  }

  bool _inConsole(FocusNode node) {
    final console = widget.consoleKey.currentContext;
    final context = node.context;
    if (console == null || context == null) {
      return false;
    }
    var found = false;
    context.visitAncestorElements((element) {
      found = identical(element, console);
      return !found;
    });
    return found;
  }

  /// Keeps the keyboard in the console when the key it was on goes grey or
  /// goes away.
  ///
  /// A key the player has just pressed often stops being pressable because of
  /// that press: in the guided first level every key goes grey the moment it
  /// has been used (D-066), a full row greys the whole pad, Clear greys itself,
  /// and a program set running greys the slots. Some go altogether: either of
  /// the review invitation's keys puts the invitation away. Flutter then gives
  /// focus back to whatever had it before -- in the lesson, the back arrow the
  /// player tabbed past, five times in a row; after the invitation, the same
  /// back arrow, where a second Enter would leave the level.
  ///
  /// So focus goes where the player's next press is: during the lesson to the
  /// key the arrow points at, otherwise to the blue key if it is live, and
  /// otherwise to the first live command key. A focus that leaves a key that
  /// is still live was moved by Tab or by a click, and is left where it went.
  void _onFocusMoved() {
    final primary = FocusManager.instance.primaryFocus;
    if (!mounted || primary == null) {
      return;
    }
    if (primary != _screen && !primary.ancestors.contains(_screen)) {
      // Another route -- a slot's editor over this screen -- which hands the
      // focus back when it closes. What was known stays known until then.
      return;
    }
    final lost = _consoleFocus;
    _consoleFocus = _inConsole(primary) ? primary : null;
    if (lost == null || lost == primary) {
      return;
    }
    // A node whose control has left the tree still answers that it can take
    // focus -- with no ancestors, nothing says otherwise -- and keeps the
    // context it was last given. Only that context's element knows it is
    // gone.
    final context = lost.context;
    final gone = context == null || !context.mounted;
    if (!lost.canRequestFocus || gone) {
      _handFocusOn(lost, primary);
    }
  }

  static FocusNode? _live(FocusNode? node) {
    final context = node?.context;
    return node != null &&
            node.canRequestFocus &&
            context != null &&
            context.mounted
        ? node
        : null;
  }

  void _handFocusOn(FocusNode lost, FocusNode fallback) {
    FocusNode? target;
    if (_session.isCoaching) {
      final asked = _session.coachCommand;
      target = _live(asked == null ? _actionNode : _commandNodes[asked]);
    }
    target ??= _live(_actionNode);
    for (final command in _session.availableCommandsFor(ProgramSection.main)) {
      target ??= _live(_commandNodes[command]);
    }
    if (target == null && lost == _actionNode && widget.recording) {
      _actionFocusOwedAt = fallback;
    }
    target?.requestFocus();
  }

  void _addCommand(RobotCommand command) {
    if (ConsoleRules.commandLive(
      _session,
      widget.section,
      command,
      recording: widget.recording,
    )) {
      _session.addCommand(widget.section, command);
    }
  }

  void _deleteLast() {
    if (ConsoleRules.canClear(
      _session,
      widget.section,
      recording: widget.recording,
    )) {
      _session.removeLastCommand(widget.section);
    }
  }

  void _step({required bool forward}) {
    if (widget.recording) {
      return;
    }
    if (forward) {
      _session.stepForward();
    } else {
      _session.stepBack();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: GameKeyboard.shortcuts,
      child: Actions(
        // Every action is enabled and does nothing when its control would do
        // nothing. A disabled action lets its key fall through to the app's
        // own, and there the arrows move focus about the screen: an arrow
        // pressed at a greyed key in the lesson would walk the keyboard off
        // somewhere instead of doing nothing, which is what the key does.
        actions: {
          AddCommandIntent: CallbackAction<AddCommandIntent>(
            onInvoke: (intent) => _addCommand(intent.command),
          ),
          RunOrStopIntent: CallbackAction<RunOrStopIntent>(
            onInvoke: (_) => ConsoleRules.runOrStop(
              _session,
              recording: widget.recording,
            )?.call(),
          ),
          DeleteLastIntent: CallbackAction<DeleteLastIntent>(
            onInvoke: (_) => _deleteLast(),
          ),
          StepIntent: CallbackAction<StepIntent>(
            onInvoke: (intent) => _step(forward: intent.forward),
          ),
          BackToListIntent: CallbackAction<BackToListIntent>(
            onInvoke: (_) => Navigator.of(context).maybePop(),
          ),
        },
        child: Listener(
          // A click while a delivery is saved is the player choosing where to
          // be next, and the blue key does not take the keyboard back over it.
          onPointerDown: (_) => _actionFocusOwedAt = null,
          child: Focus(
            focusNode: _screen,
            // Takes the keyboard as the level opens, so an arrow works before
            // anything has been tabbed to. A control that is tabbed to sits
            // inside it and passes its keys up through it.
            autofocus: true,
            includeSemantics: false,
            onKeyEvent: (_, event) {
              // A key is a touch as far as the demonstration is concerned: it
              // hands the level back (D-060).
              if (event is KeyDownEvent) {
                _session.cancelDemo();
              }
              return KeyEventResult.ignored;
            },
            child: _KeyboardScope(state: this, child: widget.child),
          ),
        ),
      ),
    );
  }
}

class _KeyboardScope extends InheritedWidget {
  const _KeyboardScope({required this.state, required super.child});

  final _GameKeyboardState state;

  @override
  bool updateShouldNotify(_KeyboardScope old) => old.state != state;
}
