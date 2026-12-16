import 'dart:io';

import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/board_view.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier_bot/l10n/app_localizations.dart';

/// How big is a cell, really, on every board shape and every phone?
///
/// This was written to check the board against what `ScreenLayout` predicted,
/// and it failed immediately: the prediction said 384 dp of board on a 360 dp
/// phone and the page gave 88. Instrumenting the column showed where the
/// height goes on a 360x640 screen:
///
///     app bar          56
///     objective panel 112   (level 1 pins its instruction open; 48 collapsed)
///     board            88   <- what is left
///     console         384   <- ScreenLayout modelled this as 172
///
/// The console is more than twice what the arithmetic assumed, so the board
/// was starved on every short screen and the sizing that was meant to prevent
/// it was never wired to the board at all.
///
/// The board is now sized from the space it is handed rather than from a
/// forecast, which stops the lie but does not create room. **The floors below
/// are what the game does today, not what it should do.** Every one of them is
/// under the 44 dp touch floor except on the largest phone:
///
///                    before the turn   either way   quiet console
///     360x640   worst    12.6 dp          14.7 dp       15.3 dp
///     390x844   worst    26.3 dp          30.6 dp       35.0 dp
///     412x915   worst    39.3 dp          45.8 dp       46.8 dp   <- clears 44
///     430x932   worst    44.5 dp          52.0 dp       49.7 dp
///
/// The third column is after the console gave up two panels -- the status line
/// and the MAIN strip both lost a maple backing -- and gained real insets, its
/// content having previously been drawn over its own frame. The first is worth
/// more height than the second costs on three of the four devices; on the
/// largest, where the worst shape is a different one, it costs 2.3 dp and the
/// cell is still comfortably over the target.
///
/// The second column is with the board free to be presented a quarter turn
/// from how its level is authored, whichever way gives the bigger cell. Ten of
/// the fourteen shapes are turned on a phone, which says the board's box is
/// wider than it is tall there -- the opposite of the screen it sits on.
///
/// A gap remains at the small end: 15.3 dp is still a third of the touch
/// floor. Closing it means the console giving up height on a short screen --
/// the side placement `ScreenLayout` already computes, or a compact mode --
/// and that is a design decision, not a patch. Until it is made, this guards
/// the numbers so they cannot quietly get worse.
/// 360 dp is this game's stated width floor -- the run row is built to keep
/// its controls on one line down to exactly that, and the layout's own tests
/// have used it as the smallest case since they were written. 320x568 was
/// tried here and is not in the list: below 360 the run row overflows by two
/// pixels, and the honest response to that is to say the floor is 360 rather
/// than to carry a permanently red test or to widen support by accident.
const _devices = <String, ({Size size, double floor})>{
  '360x640 common android': (size: Size(360, 640), floor: 15.0),
  '390x844 modern': (size: Size(390, 844), floor: 34.0),
  '412x915 pixel': (size: Size(412, 915), floor: 46.0),
  '430x932 large': (size: Size(430, 932), floor: 49.0),
};

/// What a cell should be, and is not below 430 dp of screen.
const _touchFloor = 44.0;

void main() {
  const loader = LevelLoader();

  /// One level per distinct board shape. The layout is a function of columns
  /// and rows alone, so two levels of the same shape ask the same question --
  /// and 42 levels across five devices is 210 full page builds for no extra
  /// coverage.
  Future<List<LevelDefinition>> shapes(WidgetTester tester) async {
    // Reading the level files is real I/O, so it only completes outside the
    // fake async zone the tester installs. Without runAsync the test hangs
    // rather than fails.
    late List<LevelDefinition> levels;
    await tester.runAsync(() async {
      final seen = <String>{};
      final out = <LevelDefinition>[];
      for (final path in LevelCatalog.allPaths) {
        final level = loader.decode(
          await File(path).readAsString(),
          sourceName: path,
        );
        if (seen.add('${level.width}x${level.height}')) out.add(level);
      }
      levels = out;
    });
    return levels;
  }

  for (final entry in _devices.entries) {
    testWidgets('cells hold their ground on ${entry.key}', (tester) async {
      final levels = await shapes(tester);
      tester.view.physicalSize = entry.value.size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final shrunk = <String>[];
      final overflowing = <String>[];
      for (final level in levels) {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: CourierTheme.build(),
            builder: CourierTheme.surface(),
            home: GameScreen(
              level: level,
              levelNumber: 1,
              levelCount: levels.length,
              onCompleted: (_) async {},
            ),
          ),
        );
        // Settle rather than pump once: the objective panel animates, and a
        // measurement taken 32 ms in reads a mid-animation height.
        await tester.pumpAndSettle(const Duration(milliseconds: 32));

        final board = tester.getSize(find.byType(BoardView));
        // The board may be presented turned, so the cell is read off whichever
        // side has the level's rows on it.
        final turned = tester.widget<BoardView>(find.byType(BoardView)).turned;
        final cell = turned
            ? board.width / level.height
            : board.height / level.height;
        final shape =
            '${level.id} ${level.width}x${level.height}'
            '${turned ? ' (turned)' : ''}';

        if (cell < entry.value.floor) {
          shrunk.add('$shape: ${cell.toStringAsFixed(1)}dp cell');
        }
        // The board sits in a Center, so one bigger than its box is not
        // clipped -- it is drawn over the console.
        if (board.width > entry.value.size.width + 0.5 ||
            board.height > entry.value.size.height + 0.5) {
          overflowing.add(
            '$shape: ${board.width.toStringAsFixed(1)}x'
            '${board.height.toStringAsFixed(1)}',
          );
        }
      }

      expect(overflowing, isEmpty, reason: overflowing.join('\n'));
      expect(
        shrunk,
        isEmpty,
        reason:
            'cells fell below the ${entry.value.floor.toStringAsFixed(0)}dp '
            'this device manages today (the target is '
            '${_touchFloor.toStringAsFixed(0)}dp):\n${shrunk.join('\n')}',
      );
    });
  }
}
