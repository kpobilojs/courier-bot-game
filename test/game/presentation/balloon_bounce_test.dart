import 'package:courier_bot/game/application/game_session.dart';
import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:courier_bot/game/presentation/board_painter.dart';
import 'package:courier_bot/game/presentation/board_view.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier_bot/l10n/app_localizations.dart';

/// A robot thrown back off the ice by a balloon ends where it started.
///
/// That makes it indistinguishable, by its two ends alone, from a robot that
/// drove into a wall and never moved -- and they must not look the same. One
/// stayed put; the other drove the length of the ice, hit something, and came
/// back. The collision belongs where the impact was, not where the robot
/// happens to be standing when the beat is over.
void main() {
  LevelDefinition level() => LevelDefinition(
    schemaVersion: 4,
    id: 'bounce',
    packId: 'test',
    title: 'Bounce',
    instruction: 'Deliver the parcel.',
    width: 6,
    height: 3,
    robotStart: const GridPosition(0, 1),
    robotDirection: Direction.east,
    parcelPosition: const GridPosition(0, 1),
    dockPosition: const GridPosition(5, 1),
    walls: const {},
    ice: {
      const GridPosition(1, 1),
      const GridPosition(2, 1),
      const GridPosition(3, 1),
    },
    balloons: {const GridPosition(4, 1)},
    allowedCommands: const {RobotCommand.forward, RobotCommand.action},
    instructionLimit: 8,
    procedureSlots: 0,
    parCommands: 8,
  );

  testWidgets('the robot drives the ice, hits, and comes back', (tester) async {
    final session = GameSession(level: level())
      ..addCommand(ProgramSection.main, RobotCommand.forward);
    addTearDown(session.dispose);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              height: 360,
              child: BoardView(session: session),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    BoardFrame frame() {
      final paint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(BoardView),
          matching: find.byType(CustomPaint),
        ),
      );
      return (paint.painter! as BoardPainter).frame;
    }

    session.stepForward();

    final xs = <double>[];
    final bumps = <double>[];
    for (var i = 0; i < 14; i++) {
      await tester.pump(const Duration(milliseconds: 24));
      xs.add(frame().pose.x);
      bumps.add(frame().bump);
    }
    await tester.pumpAndSettle();

    // It went somewhere. A robot that simply failed to move never leaves 0.
    expect(
      xs.reduce((a, b) => a > b ? a : b),
      greaterThan(2),
      reason: 'the robot never travelled up the ice',
    );

    // And it came home: the ride ends where it began, on the far side of a
    // journey rather than by not taking one.
    expect(session.visibleState.position, const GridPosition(0, 1));
    expect(frame().pose.x, closeTo(0, 0.001));

    // The impact is somewhere in the middle, not at the ends. This is the
    // assertion that fails if the bounce is drawn as a collision in place.
    final peak = bumps.indexOf(bumps.reduce((a, b) => a > b ? a : b));
    expect(bumps[peak], greaterThan(0.5), reason: 'no impact was drawn at all');
    expect(
      xs[peak],
      greaterThan(1.5),
      reason: 'the hit was drawn back at the start rather than at the balloon',
    );
  });
}
