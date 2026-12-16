import 'dart:math' as math;
import 'dart:ui' show Size;

/// Where [ScreenLayout.of] would put the console. Not wired: the arrangement
/// the screen actually uses is [BoardArrangement].
enum ConsolePlacement {
  /// Under the board. The normal case on a phone held upright.
  below,

  /// Beside the board, as a column. Taken when the free area is too short to
  /// hold both — a phone on its side, or a browser tab.
  beside,
}

/// How the game screen stands in its window (D-070).
///
/// The header, the hint and the console are one column of one width in both,
/// and nothing in that column changes size between them. Only the board moves.
enum BoardArrangement {
  /// Header, hint, board and console stacked in the column, the board taking
  /// whatever height the column leaves it. A phone held upright.
  vertical,

  /// Header, hint and console in the column, and the board beside it in the
  /// rest of the window at the window's full height. A desktop tab.
  horizontal,
}

/// How the game screen divides itself.
///
/// Controls first, board second. That order is the whole design: the console
/// takes the least it needs for comfortable use and the board gets everything
/// left. It used to be the other way round, and on a 360x640 phone the board
/// came out 130 dp with a 143 dp band of nothing under it — a hole bigger than
/// the board, and cells of 26 dp against a 44 dp touch floor.
///
/// Pure arithmetic, so it can be checked without looking at anything.
class ScreenLayout {
  const ScreenLayout({
    required this.placement,
    required this.compactHeader,
    required this.cell,
    required this.boardWidth,
    required this.boardHeight,
    required this.consoleExtent,
  });

  /// Minimum the console needs, measured off what is actually laid out:
  /// a 40 dp slot strip, 48 dp of command buttons, a 48 dp run bar, three
  /// 8 dp gaps and 12 dp of padding. 44 dp is the touch floor and nothing
  /// interactive goes under it.
  static const consoleBelow = 172.0;

  /// The same controls stacked in a column need width rather than height.
  static const consoleBeside = 200.0;

  static const headerFull = 90.0;
  static const headerCompact = 34.0;

  /// Below this much free height the console moves to the side.
  ///
  /// Deliberately a height and not an aspect ratio: an aspect test would move
  /// the console on a 768x1024 tablet held upright, which has ample room, and
  /// leave it below on a 844x390 phone on its side, which has none. What
  /// decides is whether the two fit stacked, and that is a height question.
  static const sideThreshold = 340.0;

  /// No cell in the column grows past this. Without it a 4x4 level on a
  /// tablet gives 190 dp cells and the board reads as a mock-up for the
  /// partially sighted.
  ///
  /// The column only. A board standing beside the column has [maxCellBeside]
  /// (D-070): that arrangement exists to give the board the room a desktop tab
  /// has, and 96 dp there would put the empty paper back either side of it.
  static const maxCell = 96.0;

  /// No cell beside the column grows past this (D-070, the owner's choice of
  /// 2026-09-17).
  ///
  /// Without it the board grew with the window and nothing else did: at
  /// 1920x1080 level 50 was a 1056 dp plate beside a 640 dp column that had
  /// been pushed to the window's edge, and a 3x3 board reached 352 dp cells.
  ///
  /// Chosen from renders of 144, 160 and 192 at 1366x768, 1920x1080 and
  /// 2560x1440. 192 is the one that leaves the laptop windows alone: at
  /// 1280x800 and 1366x768 levels 50 and 5 keep the sizes they had, and in the
  /// whole catalogue only level 9 at either and level 1 at 1280x800 are
  /// touched, 3x3 and 3x4 boards whose cells were already past 192. 160 cut
  /// level 5 by a tenth at 1366x768 and 144 cut ten levels at 1280x800. At
  /// 2560x1440 the smaller two left a board that looked lost beside a column
  /// the height of the window.
  ///
  /// Twice [maxCell], and 384 physical px at DPR 2, so the 512 px floor art
  /// is still drawn from its own pixels or its mips and never enlarged below
  /// DPR 2.67.
  ///
  /// Not enough on its own for a long board: see [maxBoardSideBeside].
  static const maxCellBeside = 192.0;

  /// No board beside the column is longer than this on either side (D-070):
  /// five cells at [maxCellBeside], level 50's plate on a large window.
  ///
  /// [maxCellBeside] stops a board growing with the window, but not a long
  /// one. A board seven cells long reached the window's width at 1920x1080
  /// before its cells reached 192 dp: 1256 dp of board, the column pushed back
  /// to the window's edge and no paper either side of the two. That was 17 of
  /// the catalogue's 50 levels, level 29 among them, and nine more, six cells
  /// long, kept only 52 dp either side. The owner asked that a large window no
  /// longer show the column pinned to its edge beside a giant board, and for a
  /// long board this is what does it: at 1920x1080 every level now has at
  /// least 148 dp of paper either side of the column and the board, and at
  /// 2560x1440 at least 468.
  ///
  /// It changes nothing a laptop window shows: at 1280x800 and 1366x768 the
  /// window beside the column is under 960 dp both ways, so no board there
  /// can reach it.
  ///
  /// It changes no window's arrangement while a board is at most nine cells
  /// long. A board in the column is at most [maxCell] a cell, so at most
  /// 96 x 9 = 864 dp long, and a board beside the column held to 960 is still
  /// the longer. The catalogue's longest board is seven cells, 672 dp in the
  /// column; `board_arrangement_test` checks the bound on every level.
  static const maxBoardSideBeside = 5 * maxCellBeside;

  final ConsolePlacement placement;
  final bool compactHeader;
  final double cell;
  final double boardWidth;
  final double boardHeight;

  /// Height of the console when [placement] is below, width when beside.
  final double consoleExtent;

  /// The largest board that fits in a box, in whole cells.
  ///
  /// Separate from [of] on purpose. [of] predicts the page: it subtracts a
  /// header and a console from the screen to decide where the console goes.
  /// That prediction cannot size the board, because the objective panel
  /// between them is content-sized -- on level 1, whose instruction is pinned
  /// open, it takes three lines on a 360 dp phone and the prediction was out
  /// by a factor of four.
  ///
  /// So the board is sized from the space it is actually handed, which is a
  /// measurement rather than a forecast and cannot be wrong.
  ///
  /// [ceiling] caps a cell; it is [maxCell] in the column and [maxCellBeside]
  /// beside it. [sideCeiling] caps the board's longer side; there is none in
  /// the column, and beside it it is [maxBoardSideBeside]. [ceilingsFor] gives
  /// both for an arrangement.
  static Size boardIn(
    Size box, {
    required int columns,
    required int rows,
    double ceiling = maxCell,
    double sideCeiling = double.infinity,
  }) {
    final cell = math.min(
      math.min(ceiling, sideCeiling / math.max(columns, rows)),
      math.max(0.0, math.min(box.width / columns, box.height / rows)),
    );
    return Size(cell * columns, cell * rows);
  }

  /// The bigger of the two boards a level can be shown as, and which one it is.
  ///
  /// A quarter turn is an isomorphism of this game, so a level authored tall
  /// may be *presented* wide with nothing lost. Which way round is better is
  /// not a property of the level and not a property of the device: it is a
  /// property of the box the board is handed, and that box is neither the
  /// screen nor its aspect ratio. On a 390x844 phone the console and header
  /// leave the board roughly 390 x 300 -- wider than tall -- while a 430x932
  /// phone leaves it taller than wide. The same level wants different
  /// orientations on two phones a centimetre apart in size.
  ///
  /// So there is no rule to reason about. Both are measured and the larger
  /// cell wins, which is exact, cheap, and handles the [maxCell] clamp for
  /// free. A ceiling holds both ways round alike, so a board that meets one
  /// either way round is a tie and keeps the way it was authored.
  static ({Size size, bool turned}) bestBoardIn(
    Size box, {
    required int columns,
    required int rows,
    double ceiling = maxCell,
    double sideCeiling = double.infinity,
  }) {
    final upright = boardIn(
      box,
      columns: columns,
      rows: rows,
      ceiling: ceiling,
      sideCeiling: sideCeiling,
    );
    final turned = boardIn(
      box,
      columns: rows,
      rows: columns,
      ceiling: ceiling,
      sideCeiling: sideCeiling,
    );
    // Ties keep the level as authored: a turn a player cannot benefit from is
    // a turn that only costs them their bearings.
    return turned.width * turned.height > upright.width * upright.height
        ? (size: turned, turned: true)
        : (size: upright, turned: false);
  }

  /// The ceilings in [arrangement], on a cell and on the board's longer side:
  /// [maxCell] and none in the column, [maxCellBeside] and
  /// [maxBoardSideBeside] beside it.
  static ({double cell, double side}) ceilingsFor(
    BoardArrangement arrangement,
  ) => arrangement == BoardArrangement.horizontal
      ? (cell: maxCellBeside, side: maxBoardSideBeside)
      : (cell: maxCell, side: double.infinity);

  /// Which arrangement gives this level the bigger board (D-070).
  ///
  /// [stacked] is the box the column leaves between the hint and the console;
  /// [beside] is the rest of the window next to the column, at its full height.
  /// Each is measured, not forecast (D-039), and each is given its best
  /// quarter turn (D-042) under its own ceilings ([ceilingsFor]), so what is
  /// compared is the board the player would actually get. The bigger board
  /// side wins. A tie stays vertical: that is the layout every phone already
  /// has, and a move that buys nothing only costs the familiar screen.
  ///
  /// The ceilings keep the answer where it was on a desktop. Beside the
  /// column a cell may be twice what it may be in the column, so a board
  /// capped beside the column is still bigger than it could be in it, and a
  /// window that stood the board beside the column before the ceilings does
  /// so still. The side ceiling keeps that true for a board up to nine cells
  /// long, at most 96 x 9 = 864 dp in the column against 960 beside it. A
  /// board ten long could tie at 960 and stay in the column; see
  /// [maxBoardSideBeside].
  ///
  /// A board side, and not an area or a cell: a level's two presentations have
  /// the same cells, so the side is the honest single number, and it is what
  /// the owner's design names.
  static BoardArrangement arrangementFor({
    required Size stacked,
    required Size beside,
    required int columns,
    required int rows,
  }) {
    final column = ceilingsFor(BoardArrangement.vertical);
    final inColumn = bestBoardIn(
      stacked,
      columns: columns,
      rows: rows,
      ceiling: column.cell,
      sideCeiling: column.side,
    ).size.longestSide;
    final side = ceilingsFor(BoardArrangement.horizontal);
    final alongside = bestBoardIn(
      beside,
      columns: columns,
      rows: rows,
      ceiling: side.cell,
      sideCeiling: side.side,
    ).size.longestSide;
    // A hair of tolerance, so two sides equal up to floating-point noise are
    // the tie they are rather than a coin toss.
    return alongside > inColumn + 1e-6
        ? BoardArrangement.horizontal
        : BoardArrangement.vertical;
  }

  /// Where the console goes and how tall the header is.
  ///
  /// **Not wired, and superseded.** Nothing reads [placement],
  /// [compactHeader] or [consoleExtent], and the app does not behave this way.
  /// The board does now stand beside the column on a wide window, but by
  /// [arrangementFor]'s rule (D-070): the column keeps one width and every
  /// size in it, the board moves, and the choice is a measured comparison of
  /// two boards rather than a height threshold on a forecast. The header never
  /// goes compact. This is kept, with its tests, only as the analysis that
  /// came first; delete it when nobody needs the history.
  ///
  /// [boardIn] and [arrangementFor] are the parts that are wired, and they
  /// deliberately do not use any of this.
  static ScreenLayout of({
    required double width,
    required double height,
    required int columns,
    required int rows,
    double padding = 10,
  }) {
    // A short screen loses the header's second line and its hint button before
    // it loses any of the board.
    final compact = height < 700;
    final header = compact ? headerCompact : headerFull;

    final stackedFree = height - header - consoleBelow;
    final beside = stackedFree < sideThreshold;

    final free = beside
        ? (
            width: width - consoleBeside - padding * 2,
            height: height - padding * 2,
          )
        : (width: width - padding * 2, height: stackedFree - padding * 2);

    final cell = math.min(
      maxCell,
      math.max(0.0, math.min(free.width / columns, free.height / rows)),
    );
    return ScreenLayout(
      placement: beside ? ConsolePlacement.beside : ConsolePlacement.below,
      compactHeader: compact,
      cell: cell,
      boardWidth: cell * columns,
      boardHeight: cell * rows,
      consoleExtent: beside ? consoleBeside : consoleBelow,
    );
  }
}
