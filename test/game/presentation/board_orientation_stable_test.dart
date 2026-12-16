import 'dart:io';

import 'package:courier_bot/game/presentation/board_view.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier_bot/l10n/app_localizations.dart';

/// The board must not turn while the player is watching it.
///
/// A quarter turn is an isomorphism of this game, so the presented orientation
/// is chosen by measuring both and taking the bigger board (D-041). The box it
/// is measured in changes during play: the command pad folds away while a
/// program runs and hands the board another ninety-odd dp of height. On a 3x6
/// level that was enough to swing the answer, so the player planned on a board
/// six wide and watched it run on a board six tall -- the same level, mid-play,
/// at a right angle to itself.
void main() {
  Future<bool> turnedNow(WidgetTester tester) async =>
      tester.widget<BoardView>(find.byType(BoardView)).turned;

  for (final id in const ['starter-004', 'starter-007', 'starter-011']) {
    testWidgets('$id keeps its orientation from planning into the run', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      const loader = LevelLoader();
      final path = LevelCatalog.allPaths.firstWhere(
        (path) => path.endsWith('$id.json'),
      );
      // Synchronous: real I/O never completes inside testWidgets' fake async.
      final level = loader.decode(
        File(path).readAsStringSync(),
        sourceName: id,
      );

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: CourierTheme.build(),
          builder: CourierTheme.surface(),
          home: GameScreen(
            level: level,
            levelNumber: 1,
            levelCount: 1,
            onCompleted: (_) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final planning = await turnedNow(tester);

      // A program long enough that the run is still going when it is read.
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.text('Forward'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Run'));
      await tester.pump();
      // Mid-run: far enough in that the command pad has folded away, not so
      // far that the program has finished.
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.text('Stop'),
        findsOneWidget,
        reason: 'the program should still be running when the board is read',
      );
      expect(
        await turnedNow(tester),
        planning,
        reason: 'the board turned when the program started',
      );

      // Let the run finish so no timer outlives the test.
      await tester.pumpAndSettle(const Duration(seconds: 2));
    });
  }
}
