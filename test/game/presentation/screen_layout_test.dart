import 'dart:ui' show Size;

import 'package:courier_bot/game/presentation/screen_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ScreenLayout at(double w, double h, {int cols = 5, int rows = 5}) =>
      ScreenLayout.of(width: w, height: h, columns: cols, rows: rows);

  test('the tightest phone gets a usable cell, not a 26 dp one', () {
    // The defect this layout exists to fix: on 360x640 the board was 130 dp
    // with a 143 dp band of nothing under it, giving 26 dp cells against a
    // 44 dp touch floor.
    final l = at(360, 640);
    expect(l.placement, ConsolePlacement.below);
    expect(l.compactHeader, isTrue);
    expect(l.cell, greaterThan(44));
  });

  test('a phone on its side moves the console beside the board', () {
    expect(at(844, 390).placement, ConsolePlacement.beside);
  });

  test('a tablet held upright keeps the console below', () {
    // The reason the threshold is a height and not an aspect ratio: this
    // screen is portrait and roomy, and an aspect test would have moved the
    // console for no reason.
    expect(at(768, 1024).placement, ConsolePlacement.below);
  });

  test('a roomy browser tab keeps the console below', () {
    // 660 dp leaves 454 of free height once the compact header and the console
    // are taken, which is comfortably over the threshold. The board caps out
    // at the cell ceiling either way, so moving the console sideways here
    // would buy 9 dp of cell and cost the familiar layout.
    expect(at(1366, 660).placement, ConsolePlacement.below);
  });

  test('a short browser tab moves the console beside', () {
    // Halve the height and the two no longer fit stacked.
    expect(at(1366, 420).placement, ConsolePlacement.beside);
  });

  test('cells stop growing at the ceiling', () {
    final l = at(1024, 1366, cols: 4, rows: 4);
    expect(l.cell, ScreenLayout.maxCell);
    expect(l.boardWidth, ScreenLayout.maxCell * 4);
  });

  test('the board never exceeds the space it was given', () {
    for (final size in const [
      [360.0, 640.0],
      [360.0, 800.0],
      [375.0, 667.0],
      [390.0, 844.0],
      [412.0, 915.0],
      [430.0, 932.0],
      [768.0, 1024.0],
      [1024.0, 1366.0],
      [844.0, 390.0],
      [1024.0, 768.0],
      [1366.0, 660.0],
      [1920.0, 950.0],
    ]) {
      for (final shape in const [
        [4, 4],
        [5, 5],
        [7, 3],
        [4, 6],
        [7, 6],
      ]) {
        final l = ScreenLayout.of(
          width: size[0],
          height: size[1],
          columns: shape[0],
          rows: shape[1],
        );
        final freeW = l.placement == ConsolePlacement.beside
            ? size[0] - ScreenLayout.consoleBeside
            : size[0];
        expect(
          l.boardWidth,
          lessThanOrEqualTo(freeW),
          reason: '$size $shape overflowed horizontally',
        );
        expect(
          l.boardHeight,
          lessThanOrEqualTo(size[1]),
          reason: '$size $shape overflowed vertically',
        );
      }
    }
  });

  group('arrangementFor (D-070)', () {
    BoardArrangement pick(Size stacked, Size beside, {int c = 5, int r = 5}) =>
        ScreenLayout.arrangementFor(
          stacked: stacked,
          beside: beside,
          columns: c,
          rows: r,
        );

    test('the bigger board side wins', () {
      // 1280x800, level 50: the column leaves 640 x 331, beside is 616 x 776.
      expect(
        pick(const Size(640, 331), const Size(616, 776)),
        BoardArrangement.horizontal,
      );
      // A phone: nothing beside a column that is the whole screen.
      expect(
        pick(const Size(390, 300), const Size(0, 820)),
        BoardArrangement.vertical,
      );
    });

    test('a tie stays vertical', () {
      expect(
        pick(const Size(400, 400), const Size(400, 400)),
        BoardArrangement.vertical,
      );
      expect(pick(Size.zero, Size.zero), BoardArrangement.vertical);
    });

    test('each arrangement has its own ceilings', () {
      // Both boxes would give 120 dp cells uncapped. In the column that is
      // capped to 96, so the board beside it is the bigger one.
      expect(
        pick(const Size(600, 600), const Size(600, 600)),
        BoardArrangement.horizontal,
      );
      expect(
        ScreenLayout.boardIn(const Size(600, 600), columns: 5, rows: 5),
        const Size(480, 480),
      );
      final beside = ScreenLayout.ceilingsFor(BoardArrangement.horizontal);
      expect(
        ScreenLayout.boardIn(
          const Size(600, 600),
          columns: 5,
          rows: 5,
          ceiling: beside.cell,
          sideCeiling: beside.side,
        ),
        const Size(600, 600),
      );
      expect(ScreenLayout.ceilingsFor(BoardArrangement.vertical), (
        cell: ScreenLayout.maxCell,
        side: double.infinity,
      ));
      // Beside the column the ceiling is 192: 1920x1080's box would give
      // 211 dp cells to a five by five board.
      expect(ScreenLayout.maxCellBeside, 192);
      expect(
        ScreenLayout.boardIn(
          const Size(1256, 1056),
          columns: 5,
          rows: 5,
          ceiling: beside.cell,
          sideCeiling: beside.side,
        ),
        const Size(960, 960),
      );
      // And no board beside it is longer than 960, five cells at 192. A
      // three by seven board would fill that box's 1256 dp width with 179 dp
      // cells presented wide; held to 960 it is the same length either way
      // round, so it keeps the way it was authored.
      expect(ScreenLayout.maxBoardSideBeside, 960);
      final long = ScreenLayout.bestBoardIn(
        const Size(1256, 1056),
        columns: 3,
        rows: 7,
        ceiling: beside.cell,
        sideCeiling: beside.side,
      );
      expect(long.turned, isFalse);
      expect(long.size.height, closeTo(960, 1e-9));
      expect(long.size.width, closeTo(960 * 3 / 7, 1e-9));
      final uncappedSide = ScreenLayout.bestBoardIn(
        const Size(1256, 1056),
        columns: 3,
        rows: 7,
        ceiling: beside.cell,
      );
      expect(uncappedSide.turned, isTrue);
      expect(uncappedSide.size.width, closeTo(1256, 1e-9));
      // Compared at their ceilings: 96 x 5 in the column against a board
      // beside it held under that by a narrow box, and then against one
      // capped at 192.
      expect(
        pick(const Size(640, 600), const Size(400, 1000)),
        BoardArrangement.vertical,
      );
      expect(
        pick(const Size(640, 600), const Size(2000, 2000)),
        BoardArrangement.horizontal,
      );
    });

    test('the ceilings beside the column never change which arrangement '
        'wins, on a board up to nine cells long', () {
      // The rule as it was before the ceilings: nothing capped beside the
      // column. A capped board beside the column is still at least twice the
      // cell the column may have, and held to 960 dp it is still longer than
      // 96 x 9 = 864, the longest a nine-cell board can be in the column. So
      // no box and no such shape changes answer.
      BoardArrangement uncapped(Size stacked, Size beside, int c, int r) {
        final inColumn = ScreenLayout.bestBoardIn(
          stacked,
          columns: c,
          rows: r,
        ).size.longestSide;
        final alongside = ScreenLayout.bestBoardIn(
          beside,
          columns: c,
          rows: r,
          ceiling: double.infinity,
        ).size.longestSide;
        return alongside > inColumn + 1e-6
            ? BoardArrangement.horizontal
            : BoardArrangement.vertical;
      }

      var compared = 0;
      for (final (c, r) in const [
        (3, 3),
        (3, 7),
        (4, 4),
        (5, 5),
        (6, 7),
        (4, 9),
      ]) {
        for (var sw = 0.0; sw <= 640; sw += 80) {
          for (var sh = 0.0; sh <= 1400; sh += 70) {
            for (var bw = 0.0; bw <= 2000; bw += 125) {
              for (var bh = 0.0; bh <= 1500; bh += 75) {
                final stacked = Size(sw, sh);
                final beside = Size(bw, bh);
                expect(
                  pick(stacked, beside, c: c, r: r),
                  uncapped(stacked, beside, c, r),
                  reason: '$c x $r, $stacked against $beside',
                );
                compared++;
              }
            }
          }
        }
      }
      expect(compared, greaterThan(400000));

      // Past nine cells the bound no longer holds, and this is what the
      // side ceiling's doc comment warns of: a four by ten board is 960 dp in
      // a tall column, the side ceiling holds the one beside it to the same,
      // and the tie stays vertical where nothing capped would stand it beside.
      const tallColumn = Size(640, 1000);
      const wide = Size(2000, 1500);
      expect(uncapped(tallColumn, wide, 4, 10), BoardArrangement.horizontal);
      expect(pick(tallColumn, wide, c: 4, r: 10), BoardArrangement.vertical);
    });

    test('each side is given its best quarter turn before comparing', () {
      // A 3x6 level. Upright in a wide, short column box it gets 20 dp
      // cells; turned, 40. Beside, tall and narrow, it gets 33.3 either way
      // round. Compared upright the column would lose; turned it wins.
      expect(
        pick(const Size(240, 120), const Size(100, 200), c: 3, r: 6),
        BoardArrangement.vertical,
      );
    });
  });
}
