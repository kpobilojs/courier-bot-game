import 'dart:io';

import 'package:courier_bot/game/application/game_session.dart';
import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:courier_bot/game/presentation/board_painter.dart';
import 'package:courier_bot/game/presentation/board_view.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier_bot/l10n/app_localizations.dart';

/// A plate turns the robot, and its disc turns a quarter under it.
///
/// The robot still drives in before turning. The disc does not sweep round: it
/// shows the previous quarter until halfway through the robot's turn and the
/// next one after, while the robot covers it, and replay history restores it on
/// rewind.
void main() {
  testWidgets('the robot drives in, then the plate swaps one quarter state', (
    tester,
  ) async {
    late GameSession session;
    await tester.runAsync(() async {
      final level = const LevelLoader().decode(
        await File('assets/levels/depot/starter-045.json').readAsString(),
        sourceName: 'starter-045',
      );
      session = GameSession(level: level);
    });
    addTearDown(session.dispose);

    // 045 runs north up the left column onto a plate at the top.
    for (final command in [
      RobotCommand.forward,
      RobotCommand.action,
      RobotCommand.forward,
      RobotCommand.forward,
      RobotCommand.forward,
    ]) {
      session.addCommand(ProgramSection.main, command);
    }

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
              height: 320,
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

    // Robot at (0,3) facing north, parcel at (0,2), plate at (0,0). Three
    // steps -- forward, action, forward -- put it at (0,1), one below the
    // plate; the fourth drives onto it.
    for (var i = 0; i < 3; i++) {
      session.stepForward();
      await tester.pumpAndSettle();
    }
    final start = frame().pose;
    const plate = GridPosition(0, 0);
    final sense = session.level.turntables[plate]!;
    final expectedQuarter = sense == TurnSense.left ? 3 : 1;

    // The step that drives onto it.
    session.stepForward();
    final samples = <(double y, double angle, int quarter)>[];
    for (var i = 0; i < 16; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      final f = frame();
      samples.add((
        f.pose.y,
        f.pose.angle,
        f.turntableQuarterFor(plate, sense),
      ));
    }
    await tester.pumpAndSettle();

    expect(samples, isNotEmpty);

    // While it is still travelling, it has not begun to turn. This is the
    // assertion that fails if the angle goes back to blending across the step.
    for (final s in samples) {
      final travelled = (start.y - s.$1).abs();
      if (travelled > 0.08 && travelled < 0.7) {
        expect(
          (s.$2 - start.angle).abs(),
          lessThan(0.02),
          reason: 'it began turning while still driving in',
        );
      }
    }

    // And it did turn, by a quarter, having arrived.
    final end = frame().pose;
    expect((end.angle - start.angle).abs(), closeTo(1.5708, 0.01));

    // There is no in-between angle. The disc changes once from the previous
    // quarter to the next, while the robot covers it.
    expect(
      samples.map((sample) => sample.$3),
      everyElement(anyOf(0, expectedQuarter)),
    );
    expect(samples.map((sample) => sample.$3), contains(0));
    expect(samples.map((sample) => sample.$3), contains(expectedQuarter));
    expect(frame().turntableQuarterFor(plate, sense), expectedQuarter);

    // The phase belongs to replay state, not to an orphaned animation flag.
    session.stepBack();
    await tester.pumpAndSettle();
    expect(frame().turntableQuarterFor(plate, sense), 0);
  });
}
