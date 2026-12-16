import 'dart:io';

import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier_bot/l10n/app_localizations.dart';

/// The console says what can be acted on, and nothing else.
///
/// A chip used to read "To collect" / "Carried" / "Delivered". It existed
/// because the robot is drawn over the parcel and 38 of the 42 levels started
/// them on one cell, so it was the only way to say where the parcel was. With
/// the parcel on the route it repeats the board.
///
/// Its wording was then appended to the status line's live region, on the
/// reasoning that a screen reader must not lose it. That was wrong twice over.
/// A live region re-announces its whole label on every change, so every extra
/// word is a cost paid aloud each time; and the status line already names
/// every outcome a player can act on. Whether the parcel is carried, mid-run,
/// changes nothing they can do about it.
void main() {
  testWidgets('the status line stays exactly as long as it is useful', (
    tester,
  ) async {
    const loader = LevelLoader();
    late String raw;
    await tester.runAsync(() async {
      raw = await File('assets/levels/starter/starter-001.json').readAsString();
    });
    final level = loader.decode(raw, sourceName: 'test');

    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: GameScreen(
          level: level,
          levelNumber: 1,
          levelCount: 42,
          onCompleted: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 32));

    // The chip is gone from the console.
    expect(find.text('To collect'), findsNothing);
    expect(find.text('Carried'), findsNothing);
    expect(find.text('Delivered'), findsNothing);

    // The status line is there and says the one thing there is to do.
    expect(
      find.text('Tap a command below to start the program.'),
      findsOneWidget,
    );

    // And it does not carry the parcel commentary that was briefly bolted on.
    final handle = tester.ensureSemantics();
    expect(
      find.bySemanticsLabel(RegExp('Parcel is waiting on the board')),
      findsNothing,
      reason: 'a live region re-announces every word on every change',
    );
    handle.dispose();
  });
}
