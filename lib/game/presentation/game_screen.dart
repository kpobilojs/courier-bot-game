import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../analytics/analytics.dart';
import '../../l10n/labels.dart';
import '../../review/review_invitation.dart';
import '../../review/review_invitation_prompt.dart';
import '../../theme/command_glyph.dart';
import '../../theme/courier_colors.dart';
import '../../theme/courier_theme.dart';
import '../../theme/focus_ring.dart';
import '../../theme/material_surface.dart';
import '../../theme/tactile_press.dart';
import '../application/game_session.dart';
import '../domain/command.dart';
import '../domain/level_definition.dart';
import '../domain/program.dart';
import '../domain/simulation.dart';
import 'coach_arrow.dart';
import 'board_view.dart';
import 'game_arrangement.dart';
import 'game_keyboard.dart';
import 'program_strip.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    required this.level,
    required this.levelNumber,
    required this.levelCount,
    required this.onCompleted,
    this.onNext,
    this.showDemo = false,
    this.analytics = const NoAnalytics(),
    this.reviewInvitation,
    this.boardOnLeading = BOARD_ON_LEADING,
    super.key,
  }) : assert(levelNumber > 0),
       assert(levelCount > 0),
       assert(levelNumber <= levelCount);

  final LevelDefinition level;
  final int levelNumber;
  final int levelCount;
  final Future<void> Function(int commandCount) onCompleted;
  final VoidCallback? onNext;

  /// Whether to demonstrate the level before the player's first attempt.
  ///
  /// Decided by the caller because the answer lives in progression, not here:
  /// a level already delivered needs no lesson.
  final bool showDemo;

  /// Defaults to collecting nothing, so a screen built anywhere — a test, the
  /// screenshot tool — reports nothing by accident.
  final Analytics analytics;

  /// The store review invitation, or null where there is none to make --
  /// which is every build not given a listing URL, and every screen built
  /// anywhere else, a test or the screenshot tool (D-052).
  ///
  /// Asked with [levelNumber], the catalogue position, never the level's id.
  final ReviewInvitation? reviewInvitation;

  /// Which side of the column the board stands on when there is room for it
  /// there (D-070).
  ///
  /// [BOARD_ON_LEADING] is the switch, and nothing in the app passes anything
  /// else. This exists so both sides can be rendered for the owner and held by
  /// tests without editing the constant.
  final bool boardOnLeading;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

/// The left rail this screen hangs off.
///
/// The header's back arrow and the hint's flag start here, and the title and
/// the hint's line start one icon and one gap further in. They used to be four
/// and ten dp apart respectively -- close enough to read as a mistake rather
/// than as two deliberate insets.
///
/// 27.5 is where the hint's flag already was: its panel sits 12 from the
/// screen, carries a 1.5 border and pads its content by 14. The header follows
/// it rather than the other way round, because that inset was chosen for text
/// and the header's was an accident of the back button's own geometry.
const _rail = 27.5;

/// Both rail icons are this, so their left edges agree and so do the two lines
/// of text that follow them. The back arrow was 24 and the hint's flag 18.
const _railIcon = 20.0;

/// Between a rail icon and the text it introduces.
const _railGap = 10.0;

/// Where the instruction band sits in the column: the gutter either side and
/// the gap before the board.
///
/// The only padding in `lib/` with this value, which is how a test finds the
/// band -- so the test reads it from here rather than repeating it, and an
/// edit to it cannot leave the finder matching nothing.
const courierHintPadding = EdgeInsets.fromLTRB(12, 0, 12, 8);

/// The height of one line of [words] in [style], as [scaler] draws it.
double _oneLineHeight(
  BuildContext context,
  String words,
  TextStyle? style,
  TextScaler scaler, {
  StrutStyle? strut,
}) {
  final painter = TextPainter(
    text: TextSpan(text: words, style: style),
    textDirection: Directionality.of(context),
    textScaler: scaler,
    strutStyle: strut,
    maxLines: 1,
  )..layout();
  final height = painter.height;
  painter.dispose();
  return height;
}

/// [words] in [style], as a label: held to [lineHeight] em while they stand
/// on one line, where the theme has left [style]'s line height to the face
/// ([CourierTheme.oneLine]).
///
/// For the status line, a key's name and the note under P1. None is held to
/// one line: a sentence that wraps is set at the face's own height again, so
/// its second line keeps clear of the first. Every other script gets a plain
/// [Text].
///
/// At the normal text size no status sentence a player can reach wraps in the
/// narrowest column the game supports -- the translations are held to that
/// budget by a test, `test/theme/nastaliq_lines_test.dart`, because
/// [_GameScreenState._consoleGrowth] is measured from one line. Above it they
/// do, in Urdu and in English alike, and that is where this fallback earns its
/// keep.
class _Label extends StatelessWidget {
  const _Label(this.words, {required this.style, required this.lineHeight});

  final String words;
  final TextStyle? style;
  final double lineHeight;

  @override
  Widget build(BuildContext context) {
    final strut = CourierTheme.oneLine(style, lineHeight);
    if (strut == null) {
      return Text(words, style: style);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        var measured = DefaultTextStyle.of(context).style.merge(style);
        // As [Text] draws it, so a bolder line cannot wrap where this one
        // did not.
        if (MediaQuery.boldTextOf(context)) {
          measured = measured.merge(
            const TextStyle(fontWeight: FontWeight.bold),
          );
        }
        final painter = TextPainter(
          text: TextSpan(text: words, style: measured),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          locale: Localizations.maybeLocaleOf(context),
          strutStyle: strut,
          maxLines: 1,
        )..layout(maxWidth: constraints.maxWidth);
        final oneLine = !painter.didExceedMaxLines;
        painter.dispose();
        return Text(words, style: style, strutStyle: oneLine ? strut : null);
      },
    );
  }
}

class _GameScreenState extends State<GameScreen> {
  late final GameSession _session;
  ProgramSection _selectedSection = ProgramSection.main;
  bool _recordingCompletion = false;
  bool _completionRecorded = false;
  bool _saveFailed = false;
  SimulationOutcome? _lastOutcome;

  /// Whether the review invitation is showing in the console. Only ever true
  /// on a delivered level, and only until the player answers it or goes back
  /// to editing.
  bool _inviting = false;

  /// The console's height when the invitation arrived, which it keeps until
  /// the invitation goes. The console takes the least it needs and the board
  /// the rest, so without this the invitation's own height came out of the
  /// board: on the 640 dp column a solved level 50 lost a third of its plate
  /// at the moment it was solved.
  double? _consoleHeldAt;
  final _consoleKey = GlobalKey();

  /// Whether the band is set to show the instruction, before the board's floor
  /// has had its say.
  ///
  /// A level's line is folded away until the player asks for it, except on the
  /// levels that teach the controls, where there is nothing yet to work out --
  /// those open with this true and every line showing.
  ///
  /// Not the same as "the instruction is showing" on those two levels: the
  /// floor may fold a pinned instruction that will not stand above it
  /// ([_floorFor], D-074), so there `true` is the state that can be folded and
  /// `false` the state where every line is showing. Which is why the question
  /// the rest of the screen asks is [_hintAsked] and not this flag.
  late bool _hintSetOpen = widget.level.instructionPinned;

  /// Whether the player has touched the band: it is not in the state the level
  /// opened in. True on either side of a pinned instruction's fold, and true
  /// only of an opened hint everywhere else.
  bool get _hintAsked => _hintSetOpen != widget.level.instructionPinned;
  bool _stuck = false;
  int _runsWithoutDelivery = 0;
  Timer? _stuckTimer;

  /// The column as the level opened, and where the board stands and which way
  /// round it is in this window, decided from that (D-051, D-070).
  final _placement = BoardPlacement();

  /// How long a player may sit on a level before the game points at the hint.
  static const _stuckAfter = Duration(minutes: 2);

  /// Runs that ended without a delivery before it does the same. Wall time
  /// alone counts a phone left face-up on a table; three programs that did not
  /// work is somebody actually trying.
  static const _stuckAfterFailures = 3;

  @override
  void initState() {
    super.initState();
    _session = GameSession(level: widget.level)..addListener(_onSessionChanged);
    widget.analytics.send(GameEvents.levelStarted(widget.level.id));
    if (!_hintSetOpen) {
      _stuckTimer = Timer(_stuckAfter, _markStuck);
    }
    // The first level is taught by leading the player through it rather than
    // by playing it for them (D-066). `playDemo` and its tests are left in
    // place and still work; flipping this back is changing which branch runs.
    if (widget.showDemo && _session.level.demo.isNotEmpty) {
      _session.coaching = true;
    }
  }

  void _markStuck() {
    if (!mounted || _hintSetOpen || _stuck) {
      return;
    }
    setState(() => _stuck = true);
  }

  void _toggleHint() {
    setState(() {
      _hintSetOpen = !_hintSetOpen;
      if (_hintSetOpen) {
        // Asked for and answered. The nudge has done its job and must not come
        // back to say it again. Only ever reached on a level that folds its
        // hint away: a pinned level arms no timer and is never nudged, so
        // which way its flag has just gone makes no difference here.
        _stuck = false;
        _stuckTimer?.cancel();
        _stuckTimer = null;
      }
    });
  }

  @override
  void dispose() {
    _stuckTimer?.cancel();
    _session
      ..removeListener(_onSessionChanged)
      ..dispose();
    super.dispose();
  }

  /// Progress is recorded from the outcome rather than from the Run button, so
  /// finishing a level by stepping through it counts exactly the same.
  ///
  /// Every completion is recorded, not just the first: the completion panel
  /// invites the player to find a shorter program, and a better solve has to
  /// reach the repository for that invitation to mean anything.
  void _onSessionChanged() {
    if (_session.isDemoPlaying) {
      // The demonstration runs a winning program on the player's behalf, and
      // everything that follows a delivery keys off that one outcome. Left
      // alone it wrote progress, reported `level_completed` and showed the
      // well-done panel before the player had pressed anything -- the lesson
      // taking the level away instead of teaching it.
      return;
    }
    final outcome = _session.outcome;
    final justCompleted =
        outcome == SimulationOutcome.completed &&
        _lastOutcome != SimulationOutcome.completed;
    if (outcome != null && outcome != _lastOutcome) {
      if (outcome == SimulationOutcome.completed) {
        widget.analytics.send(
          GameEvents.levelCompleted(
            widget.level.id,
            commands: _session.authoredCommandCount,
            par: widget.level.parCommands,
          ),
        );
      } else {
        widget.analytics.send(
          GameEvents.runFailed(widget.level.id, outcome.name),
        );
        _runsWithoutDelivery += 1;
        if (_runsWithoutDelivery >= _stuckAfterFailures) {
          _markStuck();
        }
      }
    }
    _lastOutcome = outcome;
    if (_inviting && outcome != SimulationOutcome.completed) {
      // Back to editing is back to playing. The invitation was shown and
      // counted when it appeared, so putting it away here loses nothing, and
      // delivering again does not bring it back.
      setState(() => _inviting = false);
    }
    if (justCompleted && !_recordingCompletion) {
      _recordCompletion();
    }
  }

  Future<void> _recordCompletion() async {
    setState(() {
      _recordingCompletion = true;
      _saveFailed = false;
    });
    var saved = true;
    try {
      await widget.onCompleted(_session.authoredCommandCount);
    } catch (_) {
      // The level is still solved; only the record of it failed. Never leave
      // the screen stuck waiting on a save that will not arrive.
      saved = false;
    }
    if (!mounted) {
      return;
    }
    // After the progress, so the invitation never races the record of the
    // level it follows, and only while the delivery is still on screen -- a
    // claim spends the invitation, so it is not made for a screen that is gone
    // or a program already being edited.
    final invitation = widget.reviewInvitation;
    final invite =
        invitation != null &&
        _session.outcome == SimulationOutcome.completed &&
        await invitation.claimAfterFinishing(widget.levelNumber);
    if (!mounted) {
      return;
    }
    setState(() {
      _recordingCompletion = false;
      _completionRecorded = _completionRecorded || saved;
      _saveFailed = !saved;
    });
    if (invite) {
      // After the frame that shows the finished level, not before it: the run
      // bar and the status line change with the delivery, so a console height
      // taken any earlier is the wrong one to hold.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _session.outcome != SimulationOutcome.completed) {
          return;
        }
        setState(() {
          _consoleHeldAt = _consoleKey.currentContext?.size?.height;
          _inviting = true;
        });
      });
    }
  }

  void _rateGame() {
    final invitation = widget.reviewInvitation;
    if (invitation != null) {
      unawaited(invitation.openListing());
    }
    setState(() => _inviting = false);
  }

  void _dismissInvitation() {
    setState(() => _inviting = false);
  }

  Future<void> _editCommand(ProgramSection section, int index) async {
    if (!_session.canEdit) {
      return;
    }
    final text = courierText(context);
    final colors = CourierColors.of(context);
    final choices = _session.availableCommandsFor(section);
    final hasRoom =
        _session.commandsFor(section).length < _session.limitFor(section);

    Widget deleteButton(BuildContext sheetContext) => TactilePress(
      child: OutlinedButton.icon(
        onPressed: () {
          _session.removeCommandAt(section, index);
          Navigator.of(sheetContext).pop();
        },
        style:
            OutlinedButton.styleFrom(
              foregroundColor: colors.danger,
              side: BorderSide(color: colors.danger.withValues(alpha: 0.6)),
            ).copyWith(
              // The press and hover washes styleFrom derives from the red,
              // without the focus one: the ring round the button is where the
              // keyboard is (D-069), and a red veil inside it read as a second
              // mark, a pink button. Transparent rather than null, because an
              // ink well that is given no focus colour takes the theme's,
              // which is a grey veil instead of a red one.
              overlayColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.pressed)
                    ? colors.danger.withValues(alpha: 0.1)
                    : states.contains(WidgetState.hovered)
                    ? colors.danger.withValues(alpha: 0.08)
                    : Colors.transparent,
              ),
            ),
        icon: const Icon(Icons.delete_outline),
        label: Text(text.deleteThisCommand),
      ),
    );

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                text.slotOfSection(index + 1, text.section(section)),
                style: Theme.of(
                  sheetContext,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 18),
              _CommandChoices(
                title: text.replaceWith,
                commands: choices,
                onSelected: (command) {
                  _session.replaceCommand(section, index, command);
                  Navigator.of(sheetContext).pop();
                },
              ),
              const SizedBox(height: 18),
              _CommandChoices(
                title: text.insertBefore,
                commands: choices,
                enabled: hasRoom,
                onSelected: (command) {
                  _session.insertCommand(section, index, command);
                  Navigator.of(sheetContext).pop();
                },
              ),
              const SizedBox(height: 18),
              _CommandChoices(
                title: text.insertAfter,
                commands: choices,
                enabled: hasRoom,
                onSelected: (command) {
                  _session.insertCommand(section, index + 1, command);
                  Navigator.of(sheetContext).pop();
                },
              ),
              const SizedBox(height: 20),
              CourierFocusRing(child: deleteButton(sheetContext)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    final theme = Theme.of(context);

    return Listener(
      // Kept for the demonstration, which is no longer the default lesson
      // (D-066) but is still reachable. It must not end the *coach*: there the
      // player's pointer is how they answer, so cancelling on it would close
      // the lesson on its first step.
      onPointerDown: (_) => _session.cancelDemo(),
      // The screen from the keyboard alone (D-069): its keys, and the focus
      // handed on when the key it is on goes grey or goes away.
      child: GameKeyboard(
        session: _session,
        section: widget.level.procedureEnabled
            ? _selectedSection
            : ProgramSection.main,
        recording: _recordingCompletion,
        consoleKey: _consoleKey,
        child: _buildScreen(context, colors, theme),
      ),
    );
  }

  /// The title plaque with the back arrow.
  ///
  /// An [AppBar] still, for what it does besides drawing -- naming the route
  /// for a screen reader, reaching up under a phone's status bar -- but no
  /// longer in the scaffold's app-bar slot, which spans the whole window. It
  /// is one part of the column now and takes the column's width, like the hint
  /// and the console under it (D-070).
  Widget _buildHeader(
    BuildContext context,
    CourierColors colors,
    ThemeData theme,
  ) {
    final text = courierText(context);
    final title = levelTitleOf(context, widget.level);
    final titleStyle = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );
    final count = text.levelOfCount(widget.levelNumber, widget.levelCount);
    final countStyle = theme.textTheme.labelMedium?.copyWith(
      color: colors.textSecondary,
    );
    // The count stands on one line and its strokes are short, so it needs
    // little more than Material's line; the title keeps the face's, which its
    // strokes use to the top of the plaque.
    final countStrut = CourierTheme.oneLine(countStyle, _countLineHeight);
    final bar = _barHeight(context, [
      (title, titleStyle, null),
      (count, countStyle, countStrut),
    ]);
    // What the scaffold's slot gave it: the toolbar, plus the system bar it
    // reaches up under on a phone.
    return SizedBox(
      height: bar + MediaQuery.paddingOf(context).top,
      child: AppBar(
        toolbarHeight: bar,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 0,
        // The title owns the whole bar and places the arrow itself. The
        // automatic back button centres a 24 dp icon in a 48 dp box, which put
        // the arrow at whatever inset that arithmetic happened to give -- eight
        // dp from the plaque's screws, and four from where the hint's flag sits
        // directly below it.
        automaticallyImplyLeading: false,
        flexibleSpace: SafeArea(
          bottom: false,
          child: Padding(
            // The same 12 as the hint below, so the two panels share an edge.
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 2),
            child: CourierMaterialSurface(
              radius: 12,
              // The board's own frame, so the two plates read as the same
              // gauge of metal. Five made the header the heaviest edge on a
              // screen whose subject is the board.
              rimWidth: 3,
              quiet: true,
              fasteners: true,
              shadowDepth: 3,
              child: const SizedBox.expand(),
            ),
          ),
        ),
        title: Row(
          children: [
            const SizedBox(width: _rail),
            Semantics(
              button: true,
              label: text.backToList,
              excludeSemantics: true,
              child: CourierFocusRing(
                shape: CourierFocusShape.circle,
                // Round the arrow rather than round its tall touch box, and
                // small enough to clear the plaque's two left screws, which
                // stand 22 dp from the arrow's middle.
                circleRadius: _railIcon / 2 + 4,
                child: InkResponse(
                  onTap: () => Navigator.of(context).maybePop(),
                  radius: 26,
                  focusColor: Colors.transparent,
                  child: Padding(
                    // Vertical only: the touch target grows up and down, where
                    // there is room, rather than sideways off the rail.
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Icon(
                      Icons.arrow_back,
                      size: _railIcon,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: _railGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                  Text(count, style: countStyle, strutStyle: countStrut),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The bar at Material's line heights, which is every script's bar but
  /// nastaliq's. What a taller bar takes comes out of the board rather than
  /// the keys, as far as the board can spare it
  /// ([GameArrangement.plainHeaderHeight]).
  static const _headerHeight = 68.0;

  /// The room the hint takes to open to its [_ObjectivePanel.maxLines], which
  /// a taller bar may not take from the board ([GameArrangement.boardKeeps]).
  ///
  /// Only measured where the face sets the lines: nothing else has a taller
  /// bar, so nothing else asks.
  static double _roomToOpenHint(BuildContext context) {
    final style = _ObjectivePanel.styleOf(context, emphasised: false);
    if (!CourierTheme.linesFromFace(style)) {
      return 0;
    }
    final scaler = MediaQuery.textScalerOf(context);
    final hint = courierText(context).hint;
    final line = _oneLineHeight(context, hint, style, scaler);
    final foldedStyle = _ObjectivePanel.styleOf(context, emphasised: true);
    final folded = _oneLineHeight(
      context,
      hint,
      foldedStyle,
      scaler,
      strut: CourierTheme.oneLine(foldedStyle, _ObjectivePanel.lineHeight),
    );
    return _ObjectivePanel.maxLines * line - math.max(_railIcon, folded);
  }

  /// The least a board in the column is left a cell, in dp, while the level
  /// stands as it opened.
  ///
  /// Measured over all 50 levels on a 360x640 phone at 100%, 115% and 130%
  /// text: every level but the two whose instruction is pinned already opens
  /// at 20.6 dp a cell or more, and no other script's pinned level opens under
  /// 23.3. So 20 is the floor the game already keeps everywhere else, made
  /// true for the two levels that break it, and it asks the board no larger
  /// than an English reader's on the same screen.
  static const _boardFloor = 20.0;

  /// Whether a pinned instruction here gives way to [_boardFloor].
  ///
  /// Only where the face sets the lines: nothing else takes the board under
  /// the floor (measured), so nothing else is offered a ceiling, and every
  /// other script keeps the band it has.
  bool _yieldsToBoard(BuildContext context) => CourierTheme.linesFromFace(
    _ObjectivePanel.styleOf(context, emphasised: false),
  );

  /// The floor handed to the arrangement this frame: the state the level opens
  /// in, on a pinned instruction, with the completion panel exempt -- offered a
  /// ceiling, its inner column takes all of it.
  ///
  /// A hint the player opened is their choice and takes the room it needs, as
  /// it does in every language, so [_hintAsked] gives the floor up.
  double _floorFor(BuildContext context, {required bool completed}) {
    if (completed ||
        !widget.level.instructionPinned ||
        _hintAsked ||
        !_yieldsToBoard(context)) {
      return 0;
    }
    return _boardFloor;
  }

  /// The height the instruction band takes folded to its one-line row, which
  /// [_boardFloor] may never squeeze it under ([GameArrangement.hintKeeps]).
  static double _foldedHintHeight(BuildContext context) {
    final style = _ObjectivePanel.styleOf(context, emphasised: true);
    if (!CourierTheme.linesFromFace(style)) {
      return 0;
    }
    final line = _oneLineHeight(
      context,
      courierText(context).hint,
      style,
      MediaQuery.textScalerOf(context),
      strut: CourierTheme.oneLine(style, _ObjectivePanel.lineHeight),
    );
    return math.max(line, _railIcon) +
        _ObjectivePanel._padding +
        courierHintPadding.vertical;
  }

  /// How much taller the console is than at Material's line heights: its
  /// status line's, held to [_StatusLine.lineHeight] where the face sets the
  /// lines. Nothing for every other script. The keys' names and the note under
  /// P1 are held to Material's own, so they add nothing.
  ///
  /// The status line stands outside the part of the console that scrolls, so
  /// on a phone short enough to cap the console all of its extra height came
  /// out of the pad ([GameArrangement.consoleGrowth]).
  ///
  /// One line, and it has no width to check that against: what keeps it true
  /// is the translations. Every status sentence a player can reach stands on
  /// one line at the normal text size in the narrowest column the game
  /// supports, and a test holds them to that budget
  /// (`test/theme/nastaliq_lines_test.dart`, D-073). Above the normal size the
  /// status is two lines in the default state in Urdu and in English both, so
  /// there is no state change left to reserve for, and nothing here is taken
  /// off the board for one.
  /// Reserving nothing is the safe answer whenever the theme does not give a
  /// figure to work from: the console then takes what it takes and the board
  /// gets the rest, which is what every script but nastaliq does anyway. A
  /// `!` here would take the screen down instead, for a theme no test builds
  /// but nothing in the type stops.
  static double _consoleGrowth(BuildContext context) {
    final theme = Theme.of(context);
    final status = theme.textTheme.bodyMedium;
    if (CourierTheme.oneLine(status, _StatusLine.lineHeight) == null) {
      return 0;
    }
    final size = status?.fontSize;
    final material = theme.typography.englishLike.bodyMedium?.height;
    if (size == null || material == null) {
      return 0;
    }
    return MediaQuery.textScalerOf(context).scale(size) *
        (_StatusLine.lineHeight - material);
  }

  /// Above and below the title and the count, where [_headerHeight] holds
  /// them at Material's line heights: 68 less their 40, halved.
  static const _headerTextRoom = 14.0;

  /// The count's line, in ems, where the face sets the plaque's lines: the
  /// least at which the foot of "لیول" keeps 1.5 dp off the plaque's lower
  /// rim at 130% text. At Material's 1.33 it came to half a dp.
  static const _countLineHeight = 1.45;

  /// The most [AppBar] scales its title's text, so the lines are measured at
  /// the size they are drawn.
  ///
  /// Copied from `_kMaxTitleTextScaleFactor` in
  /// `packages/flutter/lib/src/material/app_bar.dart`, which is private, as of
  /// Flutter 3.47.2. Nothing tells us when it moves: if a bar's title starts
  /// standing over the top of its plaque after an upgrade, grep the SDK for
  /// that symbol and bring the number back into line with it.
  static const _headerTextScaleCap = 1.34;

  /// A size to put a [TextScaler] through so two scalers can be compared by
  /// value ([GameArrangement.columnMetrics]). Body text's size, so a scaler
  /// that rounds differently across the sizes the column uses is caught at the
  /// size most of the column is set in.
  static const _metricFontSize = 14.0;

  /// How tall the bar has to be for [lines], each one line of text.
  ///
  /// [_headerHeight] for every script whose lines are Material's: 68 holds the
  /// title and the count at every text scale the bar allows. Nastaliq's are
  /// not, because the theme gives it the line height its face asks for
  /// ([CourierTheme.linesFromFace]): the title's line is 40 dp and the count,
  /// held to [_countLineHeight], 17 -- in 68, the count hung under the foot of
  /// the plaque. So a bar holding such a line is as tall as the lines plus the
  /// room English has around them, 85 dp at the normal text size. Each line
  /// is given as a [StrutStyle] where it is held to one. The room is not spare
  /// there: the tallest nastaliq strokes climb about a third of an em past the
  /// top of the line, and with less of it a title's strokes stood out over the
  /// top of the plaque.
  static double _barHeight(
    BuildContext context,
    List<(String, TextStyle?, StrutStyle?)> lines,
  ) {
    if (!lines.any((line) => CourierTheme.linesFromFace(line.$2))) {
      return _headerHeight;
    }
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: _headerTextScaleCap);
    var total = 0.0;
    for (final (words, style, strut) in lines) {
      total += _oneLineHeight(context, words, style, scaler, strut: strut);
    }
    return math.max(_headerHeight, total + 2 * _headerTextRoom);
  }

  Widget _buildScreen(
    BuildContext context,
    CourierColors colors,
    ThemeData theme,
  ) {
    final text = courierText(context);
    // Measured here rather than in the builder, which runs on every step of a
    // program.
    final boardKeeps = _roomToOpenHint(context);
    final consoleGrowth = _consoleGrowth(context);
    final hintKeeps = _foldedHintHeight(context);
    // What the column's own heights depend on besides its width
    // ([GameArrangement.columnMetrics]): the size its text is set at, the
    // language it is set in, and whether the platform is drawing every line
    // bold. A change in any of the three is not the player playing, so the
    // column is measured again rather than kept.
    final columnMetrics = (
      textScale: MediaQuery.textScalerOf(context).scale(_metricFontSize),
      locale: Localizations.maybeLocaleOf(context),
      boldText: MediaQuery.boldTextOf(context),
    );
    return Scaffold(
      body: SafeArea(
        top: false,
        child: AnimatedBuilder(
          animation: _session,
          // Built once: nothing on the plaque follows the session.
          child: _buildHeader(context, colors, theme),
          builder: (context, header) {
            final completed = _session.outcome == SimulationOutcome.completed;
            // The column D-025 asked for, now with the board free to leave it
            // (D-070). `GameArrangement` holds the header, the hint and the
            // console to one width and decides where the board stands.
            return GameArrangement(
              placement: _placement,
              columns: widget.level.width,
              rows: widget.level.height,
              topInset: MediaQuery.paddingOf(context).top,
              plainHeaderHeight: _headerHeight,
              consoleGrowth: consoleGrowth,
              boardKeeps: boardKeeps,
              boardFloor: _floorFor(context, completed: completed),
              hintKeeps: hintKeeps,
              columnMetrics: columnMetrics,
              boardOnLeading: widget.boardOnLeading,
              // Held while the review invitation shows, so in the column it
              // scrolls inside the console rather than growing it and
              // shrinking the board the moment the level is solved.
              consoleHold: _inviting ? _consoleHeldAt : null,
              header: header!,
              hint: Padding(
                padding: courierHintPadding,
                child: completed
                    ? _CompletionPanel(
                        commandCount: _session.authoredCommandCount,
                        saving: _recordingCompletion,
                        saveFailed: _saveFailed,
                      )
                    : _ObjectivePanel(
                        instruction: levelLineOf(context, widget.level),
                        open: _hintSetOpen,
                        pinned: widget.level.instructionPinned,
                        nudge: _stuck,
                        yields: _yieldsToBoard(context),
                        onToggle: _toggleHint,
                      ),
              ),
              // Controls first, board second. The console takes the least it
              // needs for comfortable use and the board is given the rest --
              // of the column, or of the window beside it.
              //
              // Sized from the space it is actually handed, not from a
              // prediction of it. The prediction subtracted a fixed header and
              // console from the screen and ignored the objective panel above,
              // which is content-sized: on levels 1 and 2, whose instructions
              // are pinned open, it takes three lines on a 360 dp phone and the
              // board came out 88 dp tall against the 384 the arithmetic
              // claimed -- 22 dp cells, on the first screen a new player sees.
              board: LayoutBuilder(
                // Handed exactly the board's size, already turned and capped,
                // so there is nothing left to work out here. A LayoutBuilder
                // rather than a plain child because it builds again in the
                // same pass whenever that size changes, and a new quarter
                // turn is always a new size: the turn read here is the one
                // the arrangement has just decided.
                builder: (context, _) =>
                    BoardView(session: _session, turned: _placement.turned),
              ),
              // Capped by the arrangement so the board keeps room in the
              // column, even at large text scales on a short screen; the
              // editor scrolls inside instead of pushing the run controls off
              // the screen.
              console: SizedBox(
                key: _consoleKey,
                width: double.infinity,
                child: CourierMaterialSurface(
                  tone: CourierSurfaceTone.shell,
                  hairline: true,
                  radius: 16,
                  // Barely there. The shell is the quietest thing on
                  // the screen and its edge is holding the console
                  // together, not asking to be looked at.
                  rimWidth: 1.5,
                  quiet: true,
                  // The slots cast almost nothing and the console
                  // should not out-shadow them: with the iron gone,
                  // the drop shadow was the thickest part of its edge
                  // and it read as a heavier line than the hairline
                  // above it.
                  shadowDepth: 2,
                  // Measured from the face now, so this is the whole
                  // of it: the rows below add 12 either side and 8
                  // under the last one. They used to be 20, 16 and 16
                  // with nothing at all at the bottom.
                  padding: const EdgeInsets.all(2),
                  child: Column(
                    // Without this the console would expand to the cap
                    // the arrangement sets and starve the board even when
                    // it needs less.
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                        child: _StatusLine(
                          session: _session,
                          section: widget.level.procedureEnabled
                              ? _selectedSection
                              : ProgramSection.main,
                        ),
                      ),
                      _ScrollingPart(
                        child: SingleChildScrollView(
                          child: Padding(
                            // The bottom inset keeps the last command row
                            // off the clip edge, so a half-shown row reads
                            // as "scroll for more" rather than as a bug.
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                            child: Column(
                              children: [
                                // In the part of the console that scrolls,
                                // under the line that says the parcel
                                // arrived. Not beside the solved-level panel
                                // over the board: there it took the board's
                                // room, and on a 360 dp phone level 29's plate
                                // had none left. Here it scrolls with the
                                // program instead.
                                if (completed && _inviting) ...[
                                  ReviewInvitationPrompt(
                                    onRate: _rateGame,
                                    onDismiss: _dismissInvitation,
                                  ),
                                  const SizedBox(height: 10),
                                ],
                                ProgramStrip(
                                  selectable: widget.level.procedureEnabled,
                                  section: ProgramSection.main,
                                  title: text.sectionMainShort,
                                  commands: _session.commandsFor(
                                    ProgramSection.main,
                                  ),
                                  limit: _session.limitFor(ProgramSection.main),
                                  activeInstruction: _session.activeInstruction,
                                  failedInstruction: _session.failedInstruction,
                                  selected:
                                      !widget.level.procedureEnabled ||
                                      _selectedSection == ProgramSection.main,
                                  canEdit:
                                      _session.canEdit && !_recordingCompletion,
                                  onSelect: () => setState(
                                    () =>
                                        _selectedSection = ProgramSection.main,
                                  ),
                                  onEditSlot: (index) =>
                                      _editCommand(ProgramSection.main, index),
                                ),
                                if (widget.level.procedureEnabled) ...[
                                  const SizedBox(height: 6),
                                  ProgramStrip(
                                    selectable: true,
                                    section: ProgramSection.procedure1,
                                    title: 'P1',
                                    commands: _session.commandsFor(
                                      ProgramSection.procedure1,
                                    ),
                                    limit: _session.limitFor(
                                      ProgramSection.procedure1,
                                    ),
                                    activeInstruction:
                                        _session.activeInstruction,
                                    failedInstruction:
                                        _session.failedInstruction,
                                    selected:
                                        _selectedSection ==
                                        ProgramSection.procedure1,
                                    canEdit:
                                        _session.canEdit &&
                                        !_recordingCompletion,
                                    onSelect: () => setState(
                                      () => _selectedSection =
                                          ProgramSection.procedure1,
                                    ),
                                    onEditSlot: (index) => _editCommand(
                                      ProgramSection.procedure1,
                                      index,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        size: 15,
                                        color: colors.textSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: _Label(
                                          text.callP1Explainer,
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                                color: colors.textSecondary,
                                              ),
                                          // Material's own line: the note's
                                          // strokes hang into the gap above
                                          // the keys and keep clear of them.
                                          lineHeight: theme
                                              .typography
                                              .englishLike
                                              .labelMedium!
                                              .height!,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                                // The pad used to fold away while a program ran,
                                // to give the board the room. It gave the board a
                                // different size during the run than during
                                // planning, so the whole screen resized when the
                                // player pressed Run and again when it stopped --
                                // and the board is the one thing they are watching.
                                // Ninety dp of console is a cheaper price than a
                                // board that changes size under a running program.
                                _CommandPad(
                                  session: _session,
                                  section: widget.level.procedureEnabled
                                      ? _selectedSection
                                      : ProgramSection.main,
                                  enabled: !_recordingCompletion,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      _RunBar(
                        session: _session,
                        section: widget.level.procedureEnabled
                            ? _selectedSection
                            : ProgramSection.main,
                        completed: completed,
                        recording: _recordingCompletion,
                        onNext: widget.onNext,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The level's line, folded away until the player asks for it.
///
/// Almost every line points at the shape of the answer, so showing it before
/// the player has looked at the board hands them the ending. Folded, it costs
/// one tap to read and nothing to ignore — and a player who has not found it
/// gets pointed at it once they have been on the level long enough, or run
/// enough programs that did not deliver, to have earned the pointer.
class _ObjectivePanel extends StatelessWidget {
  const _ObjectivePanel({
    required this.instruction,
    required this.open,
    required this.pinned,
    required this.nudge,
    required this.yields,
    required this.onToggle,
  });

  final String instruction;
  final bool open;

  /// Whether this band yields to the board's floor: the arrangement has given
  /// it a ceiling, and a pinned instruction that will not stand under that
  /// ceiling folds to its one-line row instead of taking the board
  /// ([GameArrangement.boardFloor]).
  final bool yields;

  /// A pinned line is the manual, not a hint, so nothing nudges towards it --
  /// and there is nothing to open, except where [yields] folds it to make room
  /// for the board. Folded, and once it has been opened again, it carries the
  /// chevron and the tap every other level's hint carries, because otherwise
  /// there would be no way back to the board it folded for.
  final bool pinned;
  final bool nudge;
  final VoidCallback onToggle;

  /// The most lines the hint shows when it is open.
  static const maxLines = 4;

  /// The spacing the hint sets its lines at, in ems, where the theme has not
  /// left it to the face -- and, in Urdu, the line the folded "اشارہ" keeps:
  /// one word whose strokes are 1.05 em tall has no need of the face's 2.5.
  static const lineHeight = 1.35;

  /// The hint's text: the level's line, or the bold "Hint" it is folded
  /// under.
  static TextStyle? styleOf(BuildContext context, {required bool emphasised}) {
    final colors = CourierColors.of(context);
    return CourierTheme.lineHeight(
      Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: emphasised ? colors.textSecondary : colors.textPrimary,
        fontWeight: emphasised ? FontWeight.w700 : FontWeight.w400,
      ),
      lineHeight,
    );
  }

  /// What the band puts round its text, in one place.
  ///
  /// Three things read these: the panel that draws them ([_build]), the
  /// prediction that decides the fold ([_standsIn]), and the height the
  /// arrangement is told the folded row takes
  /// ([_GameScreenState._foldedHintHeight]). Written out three times, an edit
  /// to one desynchronised the prediction from the drawing, and what that
  /// produces is a silently clipped line rather than a red test.
  static const _insetX = 14.0;
  static const _insetY = 12.0;
  static const _inset = EdgeInsets.symmetric(
    horizontal: _insetX,
    vertical: _insetY,
  );

  /// The height and the width [_inset] costs the text, with the flag and the
  /// gap after it taken off the width too.
  static const _padding = 2 * _insetY;
  static const _beside = 2 * _insetX + _railIcon + _railGap;

  @override
  Widget build(BuildContext context) {
    if (!pinned || !yields) {
      return _build(context, folded: false);
    }
    // The ceiling is the arrangement's, so the decision is taken in the same
    // layout pass that hands the board what is left.
    return LayoutBuilder(
      builder: (context, constraints) =>
          _build(context, folded: !_standsIn(constraints, context)),
    );
  }

  /// Whether the band can show the whole instruction inside [constraints].
  ///
  /// Two ways it cannot, and both fold. It does not fit the height the
  /// arrangement has left it -- which is the case the fold was written for --
  /// or it runs past [maxLines], where the band's own clamp would ellipsise
  /// its end away. The second needs no ceiling at all: a band offered all the
  /// height it asked for still draws only four lines, and a fifth disappeared
  /// into three dots with nothing to open. A folded row is one tap from every
  /// word, so it is the better answer to both.
  ///
  /// Measured in the style [Text] will draw it in, not in the style it is
  /// handed: `Text.build` merges the surrounding [DefaultTextStyle], and
  /// [MediaQuery.boldText] on top of that, and the bold nastaliq face is 13%
  /// wider than the regular one -- enough for a line more. Measured without
  /// them, the band was told it stands, was given a ceiling it could not draw
  /// in, and ran over it: level 2 in Urdu at 130% text on a 360x752 phone with
  /// the platform's bold text on overflowed the band by 46 dp, which is a
  /// painted overflow in debug and a clipped last line in release.
  bool _standsIn(BoxConstraints constraints, BuildContext context) {
    var style = DefaultTextStyle.of(
      context,
    ).style.merge(styleOf(context, emphasised: false));
    if (MediaQuery.boldTextOf(context)) {
      style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final painter = TextPainter(
      text: TextSpan(text: instruction, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.maybeLocaleOf(context),
      maxLines: maxLines,
    )..layout(maxWidth: math.max(0, constraints.maxWidth - _beside));
    final ellipsised = painter.didExceedMaxLines;
    final height = painter.height;
    painter.dispose();
    if (ellipsised) {
      return false;
    }
    return !constraints.maxHeight.isFinite ||
        height + _padding <= constraints.maxHeight;
  }

  Widget _build(BuildContext context, {required bool folded}) {
    final text = courierText(context);
    final colors = CourierColors.of(context);
    final showing = (open || pinned) && !folded;
    // A folded pinned instruction is a manual the player opens, so it carries
    // the chevron and the tap every other level's hint carries -- and so does
    // the same instruction once they have opened it, or there would be no way
    // back to the board.
    final toggleable = !pinned || folded || !open;
    // The chevron is width, and width is lines: shown beside a pinned
    // instruction the player has opened, it re-wrapped level 2's two lines
    // into three and took the board from 19.0 dp cells to 7.5. So a pinned
    // instruction that is showing keeps the panel it has always had, and the
    // way back to the board is a tap on it -- which the folded row it came
    // from taught, and which its Semantics still announces.
    final chevronShows = !pinned || folded;
    final words = showing ? instruction : text.hint;
    final style = styleOf(context, emphasised: !showing);
    final strut = showing ? null : CourierTheme.oneLine(style, lineHeight);
    // The row holds its icons at the top, level with the first line. At
    // Material's line heights a 20 dp icon and a 19 dp line agree without
    // help. A nastaliq line is 35 dp, and held to its top the bulb and the
    // chevron stood ten dp above "اشارہ" and the flag above the first line of
    // the hint. So where the face sets the lines, each icon is lowered to the
    // middle of the first one -- which for the folded "اشارہ", held to
    // [lineHeight], is no lowering at all; everywhere else it stays where it
    // was.
    double inset(double icon) => CourierTheme.linesFromFace(style)
        ? math.max(
            0,
            (_oneLineHeight(
                      context,
                      words,
                      style,
                      MediaQuery.textScalerOf(context),
                      strut: strut,
                    ) -
                    icon) /
                2,
          )
        : 0;
    const chevron = 20.0;
    // What the band is read out as. "Hint, hidden" is right for the 48 levels
    // whose line points at the answer and is being withheld until it is asked
    // for. It is wrong for a pinned manual the board's floor has folded: that
    // line is there to be read (D-027, D-066), the fold is room being made for
    // the board and not an answer being kept back, and a screen-reader user on
    // level 1 in Urdu at 130% text would have been read "hint, hidden" where
    // every other reader is read the manual. So a folded pinned band announces
    // its instruction, and carries the button role that says it opens.
    final panel = Semantics(
      label: showing || folded ? text.objective(instruction) : text.hintHidden,
      button: toggleable,
      excludeSemantics: true,
      // Information, not hardware. The chrome surface put a pinned instruction
      // through its disabled face, and a brown gradient under a heavy rim is
      // what a broken button looks like, not a manual.
      child: TactilePress(
        enabled: toggleable,
        borderRadius: BorderRadius.circular(10),
        child: CourierQuietPanel(
          radius: 10,
          selected: nudge,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: toggleable ? onToggle : null,
              focusColor: Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                padding: _inset,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: inset(_railIcon)),
                      child: Icon(
                        showing ? Icons.flag_outlined : Icons.lightbulb_outline,
                        size: _railIcon,
                        color: nudge ? colors.parcelAccent : colors.accent,
                      ),
                    ),
                    const SizedBox(width: _railGap),
                    Expanded(
                      child: Text(
                        words,
                        // Clamped so even a long line at a large text scale cannot
                        // squeeze the board off a short screen.
                        maxLines: maxLines,
                        overflow: TextOverflow.ellipsis,
                        style: style,
                        strutStyle: strut,
                      ),
                    ),
                    if (chevronShows) ...[
                      const SizedBox(width: 8),
                      Padding(
                        padding: EdgeInsets.only(top: inset(chevron)),
                        child: Icon(
                          showing ? Icons.expand_less : Icons.chevron_right,
                          size: chevron,
                          color: nudge
                              ? colors.parcelAccent
                              : colors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // A column whether the nudge shows or not, with the panel always last, so
    // it stays the same panel when the nudge comes or goes -- and a keyboard
    // on it stays on it (D-069).
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (nudge && !open && !pinned) ...[
          _StuckNudge(onTap: onToggle),
          const SizedBox(height: 6),
        ],
        CourierFocusRing(child: panel),
      ],
    );
  }
}

/// Points at the hint, once, for a player who has been at it a while.
///
/// It sits directly above the folded panel and its arrow points down at the
/// chevron, so it teaches where the hint lives rather than just announcing that
/// one exists. It never blocks: a dialog across the board would interrupt the
/// one thing the player is trying to think about.
class _StuckNudge extends StatelessWidget {
  const _StuckNudge({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = courierText(context);
    final colors = CourierColors.of(context);
    return Semantics(
      liveRegion: true,
      button: true,
      excludeSemantics: true,
      label: text.stuckSemantics,
      child: CourierPressSurface(
        radius: 8,
        rimWidth: 3,
        quiet: true,
        selected: true,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onTap,
            focusColor: Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      text.stuckText,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Aligned over the panel's chevron, pointing at it.
                  Icon(
                    Icons.arrow_downward,
                    size: 18,
                    color: colors.parcelAccent,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompletionPanel extends StatelessWidget {
  const _CompletionPanel({
    required this.commandCount,
    required this.saving,
    required this.saveFailed,
  });

  final int commandCount;
  final bool saving;
  final bool saveFailed;

  @override
  Widget build(BuildContext context) {
    final text = courierText(context);
    final colors = CourierColors.of(context);
    return Semantics(
      liveRegion: true,
      label: text.deliveryCompleteSemantics(commandCount),
      // It replaces the objective panel in the same slot, so it is the same
      // panel. Success is carried by the tick and the heading; a mint surface
      // under a warm page was a different material arriving for one screen.
      child: CourierQuietPanel(
        radius: 10,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          children: [
            Icon(Icons.check_circle, color: colors.success, size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text.deliveryComplete,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: colors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    saving
                        ? text.savingProgress
                        : saveFailed
                        ? text.saveFailed
                        // Not "par is N": a level's slots are exactly as long
                        // as its shortest program (D-026), so the count and
                        // par are the same number and saying both twice says
                        // nothing.
                        : text.completionShortest(commandCount),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: saveFailed ? colors.danger : colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One line that always answers "what is happening and why".
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.session, required this.section});

  /// The line, in ems, where the face sets it and the sentence stands on one
  /// line: the least, in steps of 0.05, at which the tallest strokes of every
  /// status keep more than 1.5 dp inside the console at 130% text -- they
  /// keep 1.75 there, 3.25 at 115% and 4.75 at 100% (docs/VISUAL_DESIGN.md,
  /// Typography). Material's 1.43 put them over its top edge from 115%, and
  /// 1.8 onto it at 130%.
  static const lineHeight = 1.95;

  final GameSession session;

  /// The section the player is editing, so the line can say when that one is
  /// full.
  final ProgramSection section;

  @override
  Widget build(BuildContext context) {
    final text = courierText(context);
    final colors = CourierColors.of(context);
    final outcome = session.outcome;

    // It used to be a line of its own above the command pad, which meant the
    // console grew a line the moment a section filled up -- and told the player
    // to tap a command in the same breath as telling them they could not. One
    // line, and it says the thing that is true.
    //
    // When two things are, it says the news and not the advice. "Main is full
    // -- edit a slot or free one up" is what the line has to offer when the
    // console has nothing else: the player is editing, the strip has no room,
    // and that is the whole state. A run that ended has a verdict, a paused one
    // has a position, a stopped one was stopped, and a program that calls an
    // empty P1 is waiting on it. Each of those is what just happened, and a
    // player who has watched the robot hit a wall is owed the wall.
    //
    // This guard used to name the one outcome it would not talk over
    // (completed) rather than the state the advice is for, so a full strip
    // swallowed every failure -- blocked, invalidAction, carriedInLoop -- and
    // the paused and stopped states with them. tool/shots/04-blocked.png was a
    // robot nose-first into a brick wall under the words "Main is full".
    //
    // Yielding costs the advice nothing: every edit clears the outcome
    // (GameSession._resetPreview), so writing over a slot on a strip that is
    // still full puts the advice straight back, at the moment it is worth
    // reading.
    final full =
        session.usedSlots(section) >= session.limitFor(section) &&
        session.canEdit &&
        switch (session.status) {
          SessionStatus.empty || SessionStatus.ready => true,
          _ => false,
        } &&
        // Not during the lesson. "Main is full -- edit a slot or free one up"
        // is advice for somebody stuck, and at the end of the guided level the
        // strip is full because the lesson filled it correctly. Shown there it
        // reads as a fault at exactly the moment the arrow is asking for Run.
        // Found by looking at the screen, not by a test.
        !session.coachWantsRun;
    if (full) {
      return Semantics(
        liveRegion: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
          child: Row(
            children: [
              Icon(
                Icons.edit_outlined,
                size: _railIcon,
                color: colors.parcelAccent,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Label(
                  text.sectionFull(text.section(section)),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colors.parcelAccent,
                    fontWeight: FontWeight.w600,
                  ),
                  lineHeight: lineHeight,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final (IconData icon, Color color) = switch (outcome) {
      SimulationOutcome.completed => (Icons.check_circle, colors.success),
      SimulationOutcome.blocked => (Icons.block, colors.danger),
      SimulationOutcome.invalidAction => (Icons.pan_tool_alt, colors.danger),
      SimulationOutcome.carriedInLoop => (Icons.loop, colors.danger),
      SimulationOutcome.objectiveNotMet => (
        Icons.hourglass_bottom,
        colors.textSecondary,
      ),
      null =>
        session.isRunning
            ? (Icons.play_circle, colors.accent)
            : session.isPaused
            ? (Icons.pause_circle, colors.accent)
            : (Icons.info_outline, colors.textSecondary),
    };

    return Semantics(
      liveRegion: true,
      // A line of text on the console, with nothing under it. It had a panel,
      // and a panel around a sentence that sits above another panel is two
      // boxes doing the work of none.
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: _Label(
                text.status(
                  session.status,
                  step: session.executedStepCount,
                  total: session.totalStepCount,
                ),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: color == colors.textSecondary
                      ? colors.textSecondary
                      : color,
                  fontWeight: FontWeight.w600,
                ),
                lineHeight: lineHeight,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommandPad extends StatelessWidget {
  const _CommandPad({
    required this.session,
    required this.section,
    required this.enabled,
  });

  final GameSession session;
  final ProgramSection section;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    // Every command the level allows, in every section, always.
    //
    // The pad used to show only what the selected section accepts, and P1 does
    // not accept Call P1 -- so choosing a section added or removed a key and
    // the console changed height under the player, taking the board with it.
    // Call P1 is greyed while P1 is being edited, which is both the truth (a
    // procedure cannot call itself) and a stiller screen.
    final commands = session.availableCommandsFor(ProgramSection.main);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final command in commands)
            () {
              // While the coach is up, exactly one key is live and it is the
              // one the arrow points at (D-066). The rule is shared with the
              // keyboard, so a greyed key is greyed to both.
              final asked = session.coachCommand == command;
              final live = ConsoleRules.commandLive(
                session,
                section,
                command,
                recording: !enabled,
              );

              return CoachArrow(
                pointing: asked,
                child: _CommandButton(
                  command: command,
                  focusNode: GameKeyboard.commandNode(context, command),
                  held: session.demoPressing == command,
                  available: session.isDemoPlaying || live,
                  onPressed: live
                      ? () => session.addCommand(section, command)
                      : null,
                ),
              );
            }(),
        ],
      ),
    );
  }
}

class _CommandButton extends StatelessWidget {
  const _CommandButton({
    required this.command,
    required this.onPressed,
    this.focusNode,
    this.held = false,
    bool? available,
  }) : available = available ?? (onPressed != null);

  final RobotCommand command;
  final VoidCallback? onPressed;

  /// The key's focus, when the screen hands the keyboard on to it (D-069).
  final FocusNode? focusNode;

  /// Held down by the demonstration rather than by a finger.
  final bool held;

  /// Whether the key is drawn live. Separate from [onPressed] because the
  /// demonstration wants a live-looking key that does nothing yet.
  final bool available;

  @override
  Widget build(BuildContext context) {
    final text = courierText(context);
    final colors = CourierColors.of(context);
    final active = available;
    final foreground = active ? colors.textPrimary : colors.textSecondary;

    return Semantics(
      button: true,
      enabled: active,
      label: text.addCommand(text.command(command)),
      excludeSemantics: true,
      child: CourierPressSurface(
        enabled: active,
        held: held,
        tone: CourierSurfaceTone.command,
        radius: 10,
        // The same rim as every other key in the console. Four made these read
        // as a heavier class of control than the run bar under them, which is
        // not a distinction the game has.
        rimWidth: 3,
        seed: command.index,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onPressed,
            focusNode: focusNode,
            focusColor: Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            hoverColor: CourierColors.of(context).commandHover,

            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CommandGlyph(
                    command: command,
                    color: foreground.withValues(alpha: active ? 1 : 0.45),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  // Flexible, so a name too long for the pad wraps inside its
                  // own key instead of running off the end of it. German's
                  // "Aufnehmen / Absetzen" overflowed a 360-point screen by
                  // 41 points; the command name is the one label in this game
                  // that must never be clipped or shortened, so the key grows
                  // a line rather than the word losing its end.
                  Flexible(
                    child: _Label(
                      text.command(command),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: foreground.withValues(alpha: active ? 1 : 0.45),
                        fontWeight: FontWeight.w700,
                      ),
                      // Material's own line: the key is taller than the name
                      // needs, and its strokes keep clear of the rim.
                      lineHeight: Theme.of(
                        context,
                      ).typography.englishLike.labelLarge!.height!,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Transport controls: step through the program, change speed, run or stop.
class _RunBar extends StatelessWidget {
  const _RunBar({
    required this.session,
    required this.section,
    required this.completed,
    required this.recording,
    required this.onNext,
  });

  final GameSession session;
  final ProgramSection section;
  final bool completed;
  final bool recording;
  final VoidCallback? onNext;

  /// Every control on this row is exactly this tall, so their faces share a
  /// baseline and the gap under each one is the same gap. Above the 44 dp
  /// touch floor with room to spare.
  static const controlHeight = 48.0;

  @override
  Widget build(BuildContext context) {
    final text = courierText(context);
    final canClear = ConsoleRules.canClear(
      session,
      section,
      recording: recording,
    );
    // One focus for the blue key whatever it says, so a keyboard on Run is
    // still on it as Stop, and as Next once the parcel is in (D-069).
    final actionFocus = GameKeyboard.actionNode(context);

    // Everything stays on one row down to a 360dp-wide phone: the fixed
    // controls are sized tightly and the action button absorbs the remainder.
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
      child: Row(
        children: [
          _Stepper(session: session, enabled: !recording),
          const SizedBox(width: 6),
          _SpeedButton(session: session),
          const SizedBox(width: 6),
          CourierPressSurface(
            enabled: canClear,
            radius: 8,
            rimWidth: 3,
            quiet: true,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                onTap: canClear ? () => session.clearCommands(section) : null,
                focusColor: Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                child: Tooltip(
                  message: text.clearSection(text.section(section)),
                  child: SizedBox(
                    width: 44,
                    height: _RunBar.controlHeight,
                    child: Icon(
                      Icons.backspace_outlined,
                      size: 20,
                      // The glyph follows its own key's state, the way the
                      // action button beside it does. It was inheriting the
                      // ambient icon colour, so a disabled key kept a
                      // full-strength mark on a face that had gone quiet.
                      color: canClear
                          ? CourierColors.of(context).textPrimary
                          : CourierColors.of(context).textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          if (session.isRunning)
            Expanded(
              child: _MaterialActionButton(
                focusNode: actionFocus,
                onPressed: session.stop,
                icon: Icons.pause,
                label: text.stop,
              ),
            )
          else if (completed && onNext != null)
            Expanded(
              child: _MaterialActionButton(
                focusNode: actionFocus,
                onPressed: !recording ? onNext : null,
                icon: Icons.arrow_forward,
                label: text.next,
                // The same blue as Run. One primary action, one colour: a
                // green button for the same slot reads as a different control.
                tone: CourierSurfaceTone.accent,
              ),
            )
          else if (completed)
            Expanded(
              child: _MaterialActionButton(
                focusNode: actionFocus,
                onPressed: !recording
                    ? () => Navigator.of(context).pop()
                    : null,
                icon: Icons.check,
                label: text.done,
                tone: CourierSurfaceTone.accent,
              ),
            )
          else
            Expanded(
              child: CoachArrow(
                // The last step of the lesson: every command is placed and the
                // only thing left is to watch it go.
                pointing: session.coachWantsRun && session.canRun,
                child: _MaterialActionButton(
                  focusNode: actionFocus,
                  // Shared with R on the keyboard. Pressing Run ends the
                  // lesson, whatever the program does.
                  onPressed: ConsoleRules.runOrStop(
                    session,
                    recording: recording,
                  ),
                  icon: session.outcome == null
                      ? Icons.play_arrow
                      : Icons.refresh,
                  label: session.outcome != null
                      ? text.runAgain
                      : session.isPaused
                      ? text.resume
                      : text.run,
                  tone: CourierSurfaceTone.accent,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MaterialActionButton extends StatelessWidget {
  const _MaterialActionButton({
    required this.onPressed,
    required this.icon,
    required this.label,
    this.focusNode,
    this.tone = CourierSurfaceTone.maple,
  });

  final VoidCallback? onPressed;
  final IconData icon;
  final String label;
  final FocusNode? focusNode;
  final CourierSurfaceTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    final enabled = onPressed != null;
    // A disabled face is pale now, so the accent tone's near-white label would
    // be reading white on cream. The label follows the face it sits on.
    final foreground = !enabled
        ? colors.textSecondary
        : tone == CourierSurfaceTone.accent
        ? colors.onAccent
        : colors.textPrimary;
    return Semantics(
      button: true,
      enabled: enabled,
      child: CourierPressSurface(
        enabled: enabled,
        tone: tone,
        radius: 10,
        // The same rim as the stepper, the speed button and the clear key. The
        // rim is part of a control's height, so a thicker one here made the
        // action button taller than its neighbours on the same row.
        rimWidth: 3,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: onPressed,
            focusNode: focusNode,
            focusColor: Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: double.infinity,
              height: _RunBar.controlHeight,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: foreground),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.session, required this.enabled});

  final GameSession session;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final text = courierText(context);
    final colors = CourierColors.of(context);
    final total = session.totalStepCount;
    final position = total == 0 ? '–' : '${session.executedStepCount}/$total';

    // No drawn shadow: the painter reserves its depth out of the widget's
    // height, so a surface that casts one paints shorter than a neighbour that
    // does not. Four controls on one row at 42, 44, 44 and 48 gave four
    // different gaps under them, which is what the row looked like.
    return CourierMaterialSurface(
      radius: 10,
      rimWidth: 3,
      quiet: true,
      drawShadow: false,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepIcon(
            icon: Icons.chevron_left,
            tooltip: text.stepBack,
            onPressed: enabled && session.canStepBack ? session.stepBack : null,
          ),
          Container(
            constraints: const BoxConstraints(minWidth: 28),
            alignment: Alignment.center,
            child: Text(
              position,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          _StepIcon(
            icon: Icons.chevron_right,
            tooltip: text.stepForward,
            onPressed: enabled && session.canStepForward
                ? session.stepForward
                : null,
          ),
        ],
      ),
    );
  }
}

class _StepIcon extends StatelessWidget {
  const _StepIcon({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    final key = TactilePress(
      enabled: onPressed != null,
      child: InkWell(
        onTap: onPressed,
        focusColor: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 36,
          height: _RunBar.controlHeight,
          child: Icon(
            icon,
            size: 22,
            color: onPressed == null
                ? colors.textSecondary.withValues(alpha: 0.35)
                : colors.accent,
          ),
        ),
      ),
    );
    return Tooltip(
      message: tooltip,
      // Inside its own box: the chevron shares one iron rim with the count
      // beside it, and a ring outside the box would lie across that rim and
      // over the count.
      child: CourierFocusRing(radius: 8, outset: -3, child: key),
    );
  }
}

class _SpeedButton extends StatelessWidget {
  const _SpeedButton({required this.session});

  final GameSession session;

  @override
  Widget build(BuildContext context) {
    final text = courierText(context);
    final colors = CourierColors.of(context);
    return Tooltip(
      message: text.playbackSpeed(text.speed(session.speed)),
      child: Semantics(
        button: true,
        label: text.playbackSpeedTap(text.speed(session.speed)),
        excludeSemantics: true,
        child: CourierPressSurface(
          radius: 10,
          rimWidth: 3,
          quiet: true,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: () => session.setSpeed(session.speed.next),
              focusColor: Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: _RunBar.controlHeight,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.speed, size: 16, color: colors.textSecondary),
                    const SizedBox(width: 5),
                    Text(
                      session.speed.shortLabel,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CommandChoices extends StatelessWidget {
  const _CommandChoices({
    required this.title,
    required this.commands,
    required this.onSelected,
    this.enabled = true,
  });

  final String title;
  final Set<RobotCommand> commands;
  final ValueChanged<RobotCommand> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final command in commands)
              _CommandButton(
                command: command,
                onPressed: enabled ? () => onSelected(command) : null,
              ),
          ],
        ),
      ],
    );
  }
}

/// The console's scrolling middle: the invitation, the program rows and the
/// pad, between the status line and the run bar.
///
/// One group for Tab, placed by what can be seen of it (D-069). Tab reads the
/// screen by where things are, and a key scrolled out of sight below the
/// console's edge is, by position, under the run bar: left to that, Tab went
/// from the pad's first row to the step keys, back up to Call P1 on the second
/// row, and through the step keys a second time.
class _ScrollingPart extends StatelessWidget {
  const _ScrollingPart({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Flexible(child: FocusTraversalGroup(child: child));
  }
}
