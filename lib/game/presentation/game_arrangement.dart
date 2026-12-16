import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../theme/courier_layout.dart';
import 'screen_layout.dart';

/// Which side of the column the board stands on when the two are side by side.
///
/// `true` puts the board on the leading side -- the left in a left-to-right
/// language, the right in Urdu and Arabic -- with the column after it.
/// `false` puts the column first, where reading starts, and the board after
/// it.
///
/// `false`, by the owner's choice of 2026-09-17 between the two renders
/// (D-070): the column on the reading side, the board after it. This is the
/// one line that changes if that is ever revisited. Written in capitals
/// because that is the name the design gave it, so the switch is found under
/// the name it was asked for by.
// ignore: constant_identifier_names
const bool BOARD_ON_LEADING = false;

/// What [GameArrangement] measured of the column as the level opened, and
/// what it last decided from that.
///
/// Two answers come out of the same measurement, and both must stay put while
/// the player plays: they built a picture of the screen and of the level on
/// the first layout, and neither may change under them.
///
/// **The arrangement.** Things inside the column change height during play --
/// the hint opens, the stuck pointer appears over it, the status line takes a
/// second line, a delivery replaces the hint with the completion panel. Any of
/// those, measured afresh, could tip a window near the boundary from one
/// arrangement to the other, and the board would leap across the screen
/// because a sentence wrapped. Holding the last answer until the window
/// changed size was not enough: the next window's answer was then taken with
/// whatever the column held at that moment, so the same window and the same
/// level could stand either way depending on whether the hint was open when
/// the window was resized.
///
/// So what is held is the measurement, not the answer. The column's heights
/// are taken on the level's first layout and every decision after that is
/// arithmetic on them and on the window, so a window gives one answer for a
/// level however it was reached.
///
/// **The quarter turn** (D-042, D-051). A quarter turn is an isomorphism of
/// this game, so a level authored tall may be presented wide, and the bigger
/// of the two measured boards wins. The box changes during play, and on a 3x6
/// level that once swung the answer mid-run: the player planned on a board
/// six wide and watched it run on a board six tall. The turn is decided in
/// the planning box -- the box the column left the board as the level opened
/// -- not in the box the board has now.
///
/// Keyed by the level's shape and by [GameArrangement.columnMetrics]. Leaving
/// the shape out meant a screen that showed one level after another in the same
/// widget kept the first one's answer; leaving the metrics out meant a text
/// size raised while standing on the level kept the heights measured at the old
/// one, and the column those describe is not on the screen any more.
///
/// Written from layout rather than through setState on purpose: it memoises a
/// measurement consumed in the same pass that never needs a rebuild of its
/// own, and the board's builder reads the turn during that pass.
class BoardPlacement {
  ({int columns, int rows, Object? metrics})? _measuredFor;

  /// The column at full width, [courierColumnWidth]: the only width at which
  /// there can be room beside it, so the only one the arrangement turns on.
  /// Taken on the first layout at that width and kept for the level.
  _ColumnHeights? _full;

  /// The column in a window narrower than itself, where the board can only
  /// stand in the column and just the quarter turn is being decided. Its
  /// heights depend on the width the text wraps to, so they are taken again
  /// when that width changes; a height-only change keeps them, because neither
  /// height is a function of the window's height -- the console is measured
  /// against [RenderGameArrangement._measuringHeight] and the band at its
  /// content's own height, before any ceiling.
  _ColumnHeights? _narrow;

  BoardArrangement _arrangement = BoardArrangement.vertical;
  bool _turned = false;

  BoardArrangement get arrangement => _arrangement;

  /// Whether the board is presented a quarter turn from how it is authored.
  bool get turned => _turned;
}

/// The heights of the column's content-sized parts at one column width.
typedef _ColumnHeights = ({double width, double hint, double console});

/// The game screen's four parts, in whichever arrangement gives the board more
/// room (D-070, the owner's design of 2026-09-17).
///
/// The header, the hint and the console always share one width:
/// [courierColumnWidth], or the window's width when that is narrower. Nothing
/// in them is scaled -- the keys are the phone's keys on every screen. The
/// board is what moves:
///
/// * **vertical** -- the column is centred and the board takes the height left
///   between the hint and the console, as on a phone;
/// * **horizontal** -- the column and the board stand side by side, the
///   column on the reading side, and are centred in the window as one group.
///   The board is as big as the window's height and the width beside the
///   column allow, up to [ScreenLayout.maxCellBeside] a cell and
///   [ScreenLayout.maxBoardSideBeside] along its longer side; the column runs
///   the window's full height, with the header at the top and the console at
///   the foot.
///
/// A render object rather than a composition of rows and columns because the
/// decision needs a measurement a composition cannot give in time: how much
/// height the column leaves the board. That is the hint's and the console's
/// height, both content-sized, and D-039 is what happened the last time it was
/// predicted instead. Laid out here, the column is measured, both boards are
/// compared, and the chosen arrangement is laid out in the same pass -- no
/// frame is ever drawn in the arrangement that loses.
class GameArrangement extends MultiChildRenderObjectWidget {
  GameArrangement({
    required this.placement,
    required this.columns,
    required this.rows,
    required Widget header,
    required Widget hint,
    required Widget board,
    required Widget console,
    this.topInset = 0,
    this.plainHeaderHeight,
    this.consoleGrowth = 0,
    this.boardKeeps = 0,
    this.boardFloor = 0,
    this.hintKeeps = 0,
    this.columnMetrics,
    this.boardOnLeading = BOARD_ON_LEADING,
    this.consoleHold,
    super.key,
  }) : super(children: [header, hint, board, console]);

  /// Where the column's measurement and the decision are kept between frames.
  /// Owned by the screen.
  final BoardPlacement placement;

  /// The level's board as authored.
  final int columns;
  final int rows;

  /// The height of the system bar the header reaches under. A board standing
  /// beside the column starts below it, where the header's content does.
  final double topInset;

  /// The header's height at Material's line heights, under [topInset], or
  /// null to take the header as it is.
  ///
  /// The console's cap in the column is taken under the header. An Urdu
  /// reader's bar is taller, because nastaliq's lines are
  /// (docs/VISUAL_DESIGN.md, Typography), and counted in full its growth came
  /// out of that cap rather than out of the board: on a 360x640 phone the cap
  /// fell by 30 dp, the first row of command keys on levels 7 and 10 slid half
  /// under the run row, and on levels 29 and 50 it went under altogether. So
  /// the growth comes out of the board's room instead, as far as the board has
  /// room beyond [boardKeeps]; what it cannot spare still comes out of the
  /// cap. Every other script's bar is this height already, and for them
  /// nothing changes.
  final double? plainHeaderHeight;

  /// How much taller the console's pinned lines are than at Material's line
  /// heights, or 0 for every script whose lines are Material's.
  ///
  /// Added to the cap taken under [plainHeaderHeight], from the same room: an
  /// Urdu status line, held to the least its strokes need, is 7 dp taller
  /// than English's, and it stands outside the part of the console that
  /// scrolls. Left to come out of that part, it pushed the first row of keys
  /// that much further under the run row on a 360x640 phone.
  final double consoleGrowth;

  /// The room the board keeps, as the level opens, from a header taller than
  /// [plainHeaderHeight].
  ///
  /// The game screen passes the room the hint takes to open: three more lines
  /// of its text, at the text size in force. Taken from that too, at 130% text
  /// on a 360x640 phone or a 390x844 one the board was left nothing at all
  /// when the hint opened. A larger text size is where the console's middle
  /// scrolls in every language, and there it still does.
  final double boardKeeps;

  /// The least a board in the column may be left a cell, in dp, as the level
  /// opens -- or 0 to leave the board the remainder of the column, as it was.
  final double boardFloor;

  /// The height the instruction band takes folded to one line, so a
  /// [boardFloor] can never squeeze it below what it draws.
  final double hintKeeps;

  /// Whatever the column's own heights depend on besides its width: the text
  /// size in force and the language it is set in.
  ///
  /// [BoardPlacement] holds the column as the level opened so that nothing the
  /// player does during play moves the board, and a change of value here is
  /// the one thing that is not the player playing -- the device's text size,
  /// or the game's language. What was measured then describes a column that is
  /// no longer on the screen, so it is measured again. Compared with `==`, so
  /// a record is the natural thing to pass.
  final Object? columnMetrics;

  /// See [BOARD_ON_LEADING].
  final bool boardOnLeading;

  /// The most height the console may take in the column while something the
  /// board must not pay for is showing in it -- the review invitation (D-052).
  /// Null otherwise.
  ///
  /// The column only. A board standing beside the column takes nothing from
  /// the console, so there the console grows up from the foot to show the
  /// whole of what arrived, and not one key moves.
  final double? consoleHold;

  /// Paper kept round a board standing beside the column, on all four sides,
  /// and so the gap between the column and the board at every window size.
  ///
  /// The same 12 the header and the hint keep from the column's edges. The
  /// board draws its frame at most 11 dp inside its box, which on a desktop is
  /// all the margin it has: without this the frame ran to within a hair of the
  /// window's edges and of the console beside it. It is not widened on a
  /// large window: what a large window has left over goes either side of the
  /// column and the board together, not between them.
  static const boardGutter = 12.0;

  @override
  RenderGameArrangement createRenderObject(BuildContext context) {
    return RenderGameArrangement(
      placement: placement,
      columns: columns,
      rows: rows,
      topInset: topInset,
      plainHeaderHeight: plainHeaderHeight,
      consoleGrowth: consoleGrowth,
      boardKeeps: boardKeeps,
      boardFloor: boardFloor,
      hintKeeps: hintKeeps,
      columnMetrics: columnMetrics,
      boardOnLeading: boardOnLeading,
      consoleHold: consoleHold,
      textDirection: Directionality.of(context),
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderGameArrangement renderObject,
  ) {
    renderObject
      ..placement = placement
      ..columns = columns
      ..rows = rows
      ..topInset = topInset
      ..plainHeaderHeight = plainHeaderHeight
      ..consoleGrowth = consoleGrowth
      ..boardKeeps = boardKeeps
      ..boardFloor = boardFloor
      ..hintKeeps = hintKeeps
      ..columnMetrics = columnMetrics
      ..boardOnLeading = boardOnLeading
      ..consoleHold = consoleHold
      ..textDirection = Directionality.of(context);
  }
}

class _ArrangementParentData extends ContainerBoxParentData<RenderBox> {}

/// Lays out [GameArrangement]'s children: header, hint, board, console, in
/// that order.
class RenderGameArrangement extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ArrangementParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ArrangementParentData> {
  RenderGameArrangement({
    required BoardPlacement placement,
    required int columns,
    required int rows,
    required double topInset,
    required bool boardOnLeading,
    required TextDirection textDirection,
    double? plainHeaderHeight,
    double consoleGrowth = 0,
    double boardKeeps = 0,
    double boardFloor = 0,
    double hintKeeps = 0,
    Object? columnMetrics,
    double? consoleHold,
  }) : _placement = placement,
       _columns = columns,
       _rows = rows,
       _topInset = topInset,
       _plainHeaderHeight = plainHeaderHeight,
       _consoleGrowth = consoleGrowth,
       _boardKeeps = boardKeeps,
       _boardFloor = boardFloor,
       _hintKeeps = hintKeeps,
       _columnMetrics = columnMetrics,
       _boardOnLeading = boardOnLeading,
       _consoleHold = consoleHold,
       _textDirection = textDirection;

  /// The arrangement this screen is standing in, as last decided.
  BoardArrangement get arrangement => _placement.arrangement;

  BoardPlacement _placement;
  set placement(BoardPlacement value) {
    if (identical(value, _placement)) return;
    _placement = value;
    markNeedsLayout();
  }

  int _columns;
  set columns(int value) {
    if (value == _columns) return;
    _columns = value;
    markNeedsLayout();
  }

  int _rows;
  set rows(int value) {
    if (value == _rows) return;
    _rows = value;
    markNeedsLayout();
  }

  double _topInset;
  set topInset(double value) {
    if (value == _topInset) return;
    _topInset = value;
    markNeedsLayout();
  }

  double? _plainHeaderHeight;
  set plainHeaderHeight(double? value) {
    if (value == _plainHeaderHeight) return;
    _plainHeaderHeight = value;
    markNeedsLayout();
  }

  double _consoleGrowth;
  set consoleGrowth(double value) {
    if (value == _consoleGrowth) return;
    _consoleGrowth = value;
    markNeedsLayout();
  }

  double _boardFloor;
  set boardFloor(double value) {
    if (value == _boardFloor) return;
    _boardFloor = value;
    markNeedsLayout();
  }

  double _hintKeeps;
  set hintKeeps(double value) {
    if (value == _hintKeeps) return;
    _hintKeeps = value;
    markNeedsLayout();
  }

  Object? _columnMetrics;
  set columnMetrics(Object? value) {
    if (value == _columnMetrics) return;
    _columnMetrics = value;
    markNeedsLayout();
  }

  double _boardKeeps;
  set boardKeeps(double value) {
    if (value == _boardKeeps) return;
    _boardKeeps = value;
    markNeedsLayout();
  }

  bool _boardOnLeading;
  set boardOnLeading(bool value) {
    if (value == _boardOnLeading) return;
    _boardOnLeading = value;
    markNeedsLayout();
  }

  double? _consoleHold;
  set consoleHold(double? value) {
    if (value == _consoleHold) return;
    _consoleHold = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  /// The console is capped in the column so the board keeps room there, even
  /// at a large text scale on a short screen: the editor scrolls inside the
  /// cap instead of pushing the run controls off the screen. [below] is the
  /// height under the header.
  static double _stackedConsoleCap(double below) =>
      math.max(below * 0.42, below - 200);

  /// The height the console is offered when its own height is being measured.
  /// Far taller than any console, so what comes back is the console and not a
  /// cap; finite, because the editor inside it is `Flexible`.
  static const _measuringHeight = 100000.0;

  /// The height a board in a column [width] wide needs for [_boardFloor] a
  /// cell, or 0 where no height buys it.
  ///
  /// The cell is the smaller of what the width and the height allow, and the
  /// board may stand either way round, so the floor is bought in whichever
  /// orientation the column is wide enough for -- the one needing the least
  /// height of those. Where the column is too narrow for the floor either way
  /// round, no height buys it and nothing is taken off the band for a cell it
  /// cannot deliver: `20 * math.min(columns, rows)` assumed the height always
  /// binds, which is true of the two levels that reach the floor today
  /// (3x4 and 4x4 in a 360 dp column) and false of, say, a 3x20 board.
  double _floorReserve(double width) {
    var need = double.infinity;
    for (final (across, down) in [(_columns, _rows), (_rows, _columns)]) {
      if (width >= _boardFloor * across) {
        need = math.min(need, _boardFloor * down);
      }
    }
    return need.isFinite ? need : 0;
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ArrangementParentData) {
      child.parentData = _ArrangementParentData();
    }
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {
    assert(
      constraints.hasBoundedWidth && constraints.hasBoundedHeight,
      'The game screen arranges itself in the window it is given, so it needs '
      'one: $constraints',
    );
    final header = firstChild!;
    final hint = childAfter(header)!;
    final board = childAfter(hint)!;
    final console = childAfter(board)!;
    assert(childAfter(console) == null);

    size = constraints.biggest;
    final window = size;
    final column = math.min(courierColumnWidth, window.width);

    BoxConstraints inColumn(double maxHeight) => BoxConstraints(
      minWidth: column,
      maxWidth: column,
      maxHeight: math.max(0, maxHeight),
    );

    // The header and the hint are offered unbounded height, as the column
    // they used to sit in offered them. Both size to their content, and the
    // completion panel sizes to its content only when nothing tells it how
    // tall it may be: offered the window, its inner column took all of it and
    // left the board and the console nothing.
    final natural = BoxConstraints(minWidth: column, maxWidth: column);
    header.layout(natural, parentUsesSize: true);
    final below = math.max(0.0, window.height - header.size.height);
    double? consoleLaidOutWith;
    void layoutConsole(double cap) {
      if (consoleLaidOutWith == cap) return;
      console.layout(inColumn(cap), parentUsesSize: true);
      consoleLaidOutWith = cap;
    }

    const gutter = GameArrangement.boardGutter;
    final besideBox = Size(
      math.max(0, window.width - column - 2 * gutter),
      math.max(0, window.height - _topInset - 2 * gutter),
    );

    // The column as the level opened, at this width and at the size and
    // language its text is set in (see [BoardPlacement]).
    final shape = (columns: _columns, rows: _rows, metrics: _columnMetrics);
    if (_placement._measuredFor != shape) {
      _placement
        .._measuredFor = shape
        .._full = null
        .._narrow = null;
    }
    final full = column == courierColumnWidth;
    var opened = full ? _placement._full : _placement._narrow;
    if (opened != null && opened.width != column) {
      opened = null;
    }

    // The column as it opened, measured once and only when there is nothing
    // held: the console offered far more height than a console takes, and the
    // band at its content's own height with nothing told to it about the
    // window. Both are then functions of the column's width alone, which is
    // what lets a height-only change keep them -- and the band's natural height
    // is what the arrangement and the quarter turn are decided from below, so a
    // [GameArrangement.boardFloor] folding the band can move neither.
    //
    // Measured here and nowhere else, because the band is a `LayoutBuilder`:
    // it decides the fold in the same pass that hands the board what is left,
    // and laying it out twice in one pass at two heights rebuilt its subtree
    // twice a frame, left its focus node notifying, and the screen never
    // settled -- `pumpAndSettle` ran out of frames.
    if (opened == null) {
      layoutConsole(_measuringHeight);
      hint.layout(natural, parentUsesSize: true);
      opened = (
        width: column,
        hint: hint.size.height,
        console: console.size.height,
      );
      if (full) {
        _placement._full = opened;
      } else {
        _placement._narrow = opened;
      }
    }
    final naturalHint = opened.hint;

    // A header taller than it is at Material's line heights takes its growth
    // from the board's room as the level opened, not from the console's cap,
    // as far as that room goes past what the board keeps (see
    // [GameArrangement.plainHeaderHeight]), and so does a console whose pinned
    // lines are taller ([GameArrangement.consoleGrowth]). Taken on the column
    // as it opened, so the cap, and every key, stays put when the hint opens.
    var stackedCap = _stackedConsoleCap(below);
    final plainHeader = _plainHeaderHeight;
    if (plainHeader != null) {
      final plainCap =
          _stackedConsoleCap(
            math.max(
              0.0,
              window.height -
                  math.min(header.size.height, _topInset + plainHeader),
            ),
          ) +
          _consoleGrowth;
      final spare = below - opened.hint - stackedCap - _boardKeeps;
      stackedCap += math.min(plainCap - stackedCap, math.max(0.0, spare));
    }

    // What the column as it opened would leave the board in this window: the
    // same arithmetic the live column is laid out by below, on the heights
    // that do not change during play. Every decision is taken in this box, so
    // the answer is a function of the window, the level's board and the column
    // as the level opened, and nothing the player has done since.
    final planningBox = Size(
      column,
      math.max(0, below - opened.hint - math.min(opened.console, stackedCap)),
    );
    final arrangement = ScreenLayout.arrangementFor(
      stacked: planningBox,
      beside: besideBox,
      columns: _columns,
      rows: _rows,
    );
    final horizontal = arrangement == BoardArrangement.horizontal;
    final ceilings = ScreenLayout.ceilingsFor(arrangement);
    final turned = ScreenLayout.bestBoardIn(
      horizontal ? besideBox : planningBox,
      columns: _columns,
      rows: _rows,
      ceiling: ceilings.cell,
      sideCeiling: ceilings.side,
    ).turned;

    // The band, laid out for this window now that it is known whether there is
    // a board in the column to keep room for. It is offered the room above what
    // the console will take and what the floor reserves -- never less than the
    // one-line row it folds to ([GameArrangement.hintKeeps]) -- and a pinned
    // instruction that will not stand in that folds to that row instead of
    // taking the board. The console's cap here is the one it is laid out with
    // below, so what is reserved is what the board is handed.
    //
    // A board standing beside the column takes nothing from the band, so there
    // the floor asks nothing of it: a ceiling would hide a manual and buy the
    // board not one dp. On an 844x390 window level 1 folded for exactly that,
    // and the board was 60.0 dp a cell either way.
    final ceiling = !horizontal && _boardFloor > 0
        ? math.max(
            _hintKeeps,
            below -
                math.min(opened.console, stackedCap) -
                _floorReserve(column),
          )
        : double.infinity;
    hint.layout(
      ceiling < naturalHint ? inColumn(ceiling) : natural,
      parentUsesSize: true,
    );
    final underHint = math.max(0.0, below - hint.size.height);

    // Beside the board there is no board in the column to keep room for, so
    // the console may have everything under the hint -- under the hint as it
    // stands now, not as it opened. The console is pinned to the foot of the
    // window, so a console capped at the room under the band's *natural*
    // height grows upward into a band the player has since opened, and paints
    // over it: 18 dp in English, 67 dp in Urdu, on an 844x390 window.
    layoutConsole(
      horizontal
          ? underHint
          : math.min(stackedCap, _consoleHold ?? double.infinity),
    );

    final double columnLeft;
    // The size comes from the area the board is handed now, so a board in
    // the column still gives way to a hint opening above it. Only the turn
    // and the arrangement come from the planning box.
    final boardSize = ScreenLayout.boardIn(
      horizontal
          ? besideBox
          : Size(column, math.max(0, underHint - console.size.height)),
      columns: turned ? _rows : _columns,
      rows: turned ? _columns : _rows,
      ceiling: ceilings.cell,
      sideCeiling: ceilings.side,
    );
    final Rect boardRect;
    if (horizontal) {
      // The column goes first unless the board was asked to: on the left in
      // a left-to-right language and on the right in Urdu or Arabic.
      final columnOnLeft =
          (_textDirection == TextDirection.ltr) != _boardOnLeading;
      // One group, centred: the column, the gutter, the board and the gutter
      // that keeps its frame off the window's edge. Where the board fills
      // the width beside the column, as level 50's does in a 1280x800 tab,
      // the group is the window and the column stands at its edge. Where the
      // board stops short of that width -- held by the window's height or by
      // a ceiling -- what is left over is shared out either side of the group
      // rather than left between the column and the board, so the column
      // never stands at the far edge of a wide window with a field of paper
      // between it and the board it drives. On a window wider than the
      // ceilings, 1920x1080 and up, every board stops short of it.
      final inset = math.max(0.0, besideBox.width - boardSize.width) / 2;
      columnLeft = columnOnLeft ? inset : window.width - inset - column;
      boardRect = Rect.fromLTWH(
        columnOnLeft
            ? columnLeft + column + gutter
            : columnLeft - gutter - boardSize.width,
        _topInset + gutter + (besideBox.height - boardSize.height) / 2,
        boardSize.width,
        boardSize.height,
      );
    } else {
      columnLeft = (window.width - column) / 2;
      boardRect = Alignment.center.inscribe(
        boardSize,
        Rect.fromLTWH(
          columnLeft,
          header.size.height + hint.size.height,
          column,
          math.max(0, underHint - console.size.height),
        ),
      );
    }
    // The board is handed exactly its own size, not its area, and that is
    // what keeps it drawn the way round just decided. Its builder runs again
    // only when its box changes, and a quarter turn of a board that is not
    // square always changes the box (a square board is never turned). Handed
    // the area, a resize that left the area alone could change the turn and
    // leave the board drawn the old way round until a key press rebuilt it.
    assert(
      !board.hasSize ||
          turned == _placement._turned ||
          board.constraints != BoxConstraints.tight(boardSize),
      'A quarter turn in a box the board already has would not be built.',
    );
    _placement
      .._arrangement = arrangement
      .._turned = turned;
    board.layout(BoxConstraints.tight(boardSize));

    (header.parentData! as _ArrangementParentData).offset = Offset(
      columnLeft,
      0,
    );
    (hint.parentData! as _ArrangementParentData).offset = Offset(
      columnLeft,
      header.size.height,
    );
    (board.parentData! as _ArrangementParentData).offset = boardRect.topLeft;
    // At the foot of the window in both arrangements, so the controls are
    // where the thumb and the eye left them, and a hint opening above does
    // not move a single key. The owner's choice of 2026-09-17 (D-070), over
    // pulling the console up under the hint to close the gap a tall window
    // leaves in the column.
    (console.parentData! as _ArrangementParentData).offset = Offset(
      columnLeft,
      window.height - console.size.height,
    );
  }

  /// The header last, over everything else.
  ///
  /// It is the order the scaffold used when the header lived in its app-bar
  /// slot: the plaque's contact shadow falls a pixel or two below the bar and
  /// lies over the top of the hint, and painting the hint over it instead was
  /// a visible change to a phone screen nobody asked to change.
  @override
  void paint(PaintingContext context, Offset offset) {
    final header = firstChild;
    var child = header == null ? null : childAfter(header);
    while (child != null) {
      final data = child.parentData! as _ArrangementParentData;
      context.paintChild(child, data.offset + offset);
      child = data.nextSibling;
    }
    if (header != null) {
      final data = header.parentData! as _ArrangementParentData;
      context.paintChild(header, data.offset + offset);
    }
  }

  /// The reverse of [paint]: whatever is drawn on top is asked first.
  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final header = firstChild;
    if (header == null) return false;
    bool hit(RenderBox box) {
      final data = box.parentData! as _ArrangementParentData;
      return result.addWithPaintOffset(
        offset: data.offset,
        position: position,
        hitTest: (result, transformed) =>
            box.hitTest(result, position: transformed),
      );
    }

    if (hit(header)) return true;
    var child = lastChild;
    while (child != null && child != header) {
      if (hit(child)) return true;
      child = childBefore(child);
    }
    return false;
  }
}
