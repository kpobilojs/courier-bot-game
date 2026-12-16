import 'dart:io';

import 'package:courier_bot/game/presentation/board_view.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier_bot/l10n/app_localizations.dart';

/// Choosing which program to edit must not move the board.
///
/// It did. The command pad showed only the commands the selected section
/// accepts, and a procedure cannot call itself, so picking P1 removed the Call
/// P1 key; and the "this section is full" line lived above the pad, so it
/// appeared and vanished with the selection too. Either one changes the
/// console's height, and the board is given whatever is left -- so the whole
/// screen jumped when the player did nothing but choose a row.
void main() {
  testWidgets('the board does not move when the edited section changes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const loader = LevelLoader();
    final path = LevelCatalog.allPaths.firstWhere(
      (path) => path.endsWith('starter-011.json'),
    );
    // Synchronous: real I/O never completes inside testWidgets' fake async.
    final level = loader.decode(
      File(path).readAsStringSync(),
      sourceName: 'starter-011',
    );
    expect(
      level.procedureEnabled,
      isTrue,
      reason: 'this test needs a level with two sections',
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: GameScreen(
          level: level,
          levelNumber: 11,
          levelCount: 42,
          onCompleted: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    Size board() => tester.getSize(find.byType(BoardView));
    final onMain = board();

    // Fill P1 so the "full" line would have fired, then select it.
    for (var i = 0; i < level.procedureSlots + 1; i++) {
      // The row's name, which on a two-section level is drawn above its
      // count rather than beside it.
      await tester.tap(find.text('P1'));
      await tester.pumpAndSettle();
      if (i == level.procedureSlots) break;
      await tester.tap(find.text('Forward'));
      await tester.pumpAndSettle();
    }

    // The state that used to add a line, so the test is not passing because
    // it never got there.
    expect(find.textContaining('is full'), findsOneWidget);
    expect(
      find.text('Call P1'),
      findsOneWidget,
      reason: 'the key stays, greyed',
    );

    expect(
      board(),
      onMain,
      reason: 'the board moved when the player chose a section',
    );
  });

  testWidgets('the board does not move when the program runs', (tester) async {
    // The command pad used to fold away during a run, to give the board the
    // room. What the player saw was the board resizing the moment they pressed
    // Run and again when it stopped -- on the one thing they are watching.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    const loader = LevelLoader();
    // A tall board, so its size is decided by the height the console leaves it.
    // A wide-and-short level is limited by the screen's width instead, and the
    // console could fold away under it without the board moving at all -- which
    // is how the first version of this test passed against the old behaviour.
    final path = LevelCatalog.allPaths.firstWhere(
      (path) => path.endsWith('starter-011.json'),
    );
    final level = loader.decode(
      File(path).readAsStringSync(),
      sourceName: 'starter-011',
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: GameScreen(
          level: level,
          levelNumber: 11,
          levelCount: 42,
          onCompleted: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    Size board() => tester.getSize(find.byType(BoardView));
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Forward'));
      await tester.pumpAndSettle();
    }
    final planning = board();

    await tester.tap(find.text('Run'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Stop'), findsOneWidget, reason: 'it should be running');
    expect(board(), planning, reason: 'the board moved when the run started');

    await tester.pumpAndSettle(const Duration(seconds: 3));
  });
}
