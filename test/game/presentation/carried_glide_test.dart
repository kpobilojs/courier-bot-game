import 'dart:math' as math;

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

/// The robot must travel the way it went, not the line between its stops.
///
/// A belt carries it several cells inside one command. Interpolating straight
/// between the two ends slid it diagonally across squares it was never on, and
/// through the corner wherever the belt turned one -- the same fault the drawn
/// route had, in the piece the player is actually watching.
void main() {
  LevelDefinition belt() {
    return LevelDefinition(
      schemaVersion: 3,
      id: 'belt-glide',
      packId: 'test',
      title: 'Belt',
      instruction: 'Deliver the parcel.',
      width: 4,
      height: 4,
      robotStart: const GridPosition(0, 0),
      robotDirection: Direction.east,
      parcelPosition: const GridPosition(3, 0),
      dockPosition: const GridPosition(3, 3),
      walls: const {},
      // On at (1,0) and south until the board runs out, so it comes to rest
      // at (1,3): the belt stops against the edge rather than failing.
      conveyors: {
        const GridPosition(1, 0): Direction.south,
        const GridPosition(1, 1): Direction.south,
        const GridPosition(1, 2): Direction.south,
      },
      allowedCommands: const {RobotCommand.forward, RobotCommand.action},
      instructionLimit: 4,
      procedureSlots: 0,
      parCommands: 4,
    );
  }

  testWidgets('a carried robot follows the belt, not the diagonal', (
    tester,
  ) async {
    final session = GameSession(level: belt())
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
              width: 320,
              height: 320,
              child: BoardView(session: session),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    RobotPose pose() {
      final paint = tester.widget<CustomPaint>(
        find.descendant(
          of: find.byType(BoardView),
          matching: find.byType(CustomPaint),
        ),
      );
      return (paint.painter! as BoardPainter).frame.pose;
    }

    session.stepForward();
    // Sample right through the step, not just at its ends: the ends agree
    // whichever way the robot took to get between them.
    final seen = <RobotPose>[];
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 24));
      seen.add(pose());
    }
    await tester.pumpAndSettle();

    expect(seen, isNotEmpty);
    for (final at in seen) {
      // Every point of the way is on the belt's own line: either still on the
      // first leg east along y = 0, or on the run south down x = 1. The
      // diagonal this replaces failed both.
      final onFirstLeg = at.y.abs() < 0.001 && at.x >= -0.001 && at.x <= 1.001;
      final onBelt = (at.x - 1).abs() < 0.001 && at.y >= -0.001;
      expect(
        onFirstLeg || onBelt,
        isTrue,
        reason: 'the robot was at (${at.x}, ${at.y}), off the belt',
      );
    }

    // And it ends where the simulation says it does, still facing east: it
    // stepped onto a southbound belt heading east, so it rides sideways and is
    // set down sideways (D-057). It used to be turned south by the belt.
    final end = pose();
    expect(end.x, closeTo(1, 0.001));
    expect(end.y, closeTo(3, 0.001));
    expect(end.angle, closeTo(math.pi / 2, 0.001));
  });

  testWidgets('a belt that turns does not turn what it is carrying', (
    tester,
  ) async {
    // The other half of the rule, and the one the owner settled after weighing
    // both readings: a run of belt cells is a run of belts, not one bent
    // ribbon, so a corner hands the robot from one belt to the next and hands
    // it over unrotated. It boards facing east and is put down facing east,
    // whatever the belt did in between.
    final level = LevelDefinition(
      schemaVersion: 3,
      id: 'belt-corner',
      packId: 'test',
      title: 'Corner',
      instruction: 'Deliver the parcel.',
      width: 4,
      height: 4,
      robotStart: const GridPosition(0, 0),
      robotDirection: Direction.east,
      parcelPosition: const GridPosition(3, 0),
      dockPosition: const GridPosition(3, 3),
      walls: const {},
      conveyors: {
        const GridPosition(1, 0): Direction.south,
        const GridPosition(1, 1): Direction.south,
        const GridPosition(1, 2): Direction.east,
        const GridPosition(2, 2): Direction.east,
      },
      allowedCommands: const {RobotCommand.forward, RobotCommand.action},
      instructionLimit: 4,
      procedureSlots: 0,
      parCommands: 4,
    );

    final session = GameSession(level: level)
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
              width: 320,
              height: 320,
              child: BoardView(session: session),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    session.stepForward();
    await tester.pumpAndSettle();

    final state = session.visibleState;
    expect(state.position, const GridPosition(3, 2));
    expect(
      state.direction,
      Direction.east,
      reason: 'the way it was facing when it boarded, corner or no corner',
    );

    final paint = tester.widget<CustomPaint>(
      find.descendant(
        of: find.byType(BoardView),
        matching: find.byType(CustomPaint),
      ),
    );
    final pose = (paint.painter! as BoardPainter).frame.pose;
    // The drawn robot agrees with the simulation: it never turned, so it is
    // still at east. This is the assertion that catches the drawing code
    // swinging the robot round the corner on its own.
    expect(pose.angle % (math.pi * 2), closeTo(math.pi / 2, 0.001));
  });
}
