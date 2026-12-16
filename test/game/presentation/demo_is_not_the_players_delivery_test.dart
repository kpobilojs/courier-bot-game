import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier_bot/l10n/app_localizations.dart';

/// The demonstration runs a winning program. It must not count as the
/// player's.
///
/// Everything downstream of a delivery keys off one outcome: progress is
/// written, `level_completed` is reported, and the well-done panel replaces
/// the run bar. If the demonstration trips that, the first level is ticked off
/// before the player has pressed anything — and the lesson has taken the level
/// away instead of teaching it.
void main() {
  LevelDefinition level() => LevelDefinition(
    schemaVersion: 2,
    id: 'demo-not-mine',
    packId: 'test',
    title: 'Demo',
    instruction: 'Deliver the parcel.',
    width: 3,
    height: 3,
    robotStart: const GridPosition(1, 2),
    robotDirection: Direction.north,
    parcelPosition: const GridPosition(1, 2),
    dockPosition: const GridPosition(1, 1),
    walls: const {},
    allowedCommands: const {RobotCommand.forward, RobotCommand.action},
    instructionLimit: 3,
    procedureSlots: 0,
    parCommands: 3,
    demo: const [
      RobotCommand.action,
      RobotCommand.forward,
      RobotCommand.action,
    ],
  );

  testWidgets('a demonstrated delivery is not recorded as the player\'s', (
    tester,
  ) async {
    final completions = <int>[];

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        home: GameScreen(
          level: level(),
          levelNumber: 1,
          levelCount: 13,
          showDemo: true,
          onCompleted: (count) async => completions.add(count),
        ),
      ),
    );

    // Right across the demonstration, including the moment its program
    // reaches the dock.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(
      completions,
      isEmpty,
      reason: 'the player has not delivered anything yet',
    );
    expect(find.text('Delivery complete'), findsNothing);

    // And the level is still there to be played. Silencing the demonstration
    // must not silence the delivery that follows it.
    await tester.tap(find.text('Pick / Drop'));
    await tester.pump();
    await tester.tap(find.text('Forward'));
    await tester.pump();
    await tester.tap(find.text('Pick / Drop'));
    await tester.pump();
    await tester.tap(find.text('Run'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(completions, [3], reason: 'this one is the player\'s');
  });
}
