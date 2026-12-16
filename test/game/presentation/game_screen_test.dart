import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/board_painter.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/theme/command_glyph.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier_bot/l10n/app_localizations.dart';

LevelDefinition _level({
  Set<GridPosition> walls = const {},
  bool pinned = false,
}) {
  return LevelDefinition(
    schemaVersion: 2,
    id: 'screen-test',
    packId: 'test',
    title: 'Screen test',
    instruction: 'Deliver the parcel.',
    instructionPinned: pinned,
    width: 4,
    height: 3,
    robotStart: const GridPosition(0, 1),
    robotDirection: Direction.east,
    parcelPosition: const GridPosition(0, 1),
    dockPosition: const GridPosition(2, 1),
    walls: walls,
    allowedCommands: const {
      RobotCommand.forward,
      RobotCommand.left,
      RobotCommand.right,
      RobotCommand.action,
    },
    instructionLimit: 6,
    procedureSlots: 0,
    parCommands: 4,
  );
}

void main() {
  // Asserted on the widget tree rather than through a SemanticsHandle so the
  // labels are checked without enabling the semantics server per test.
  Finder semanticsLabel(String label) {
    return find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );
  }

  Future<List<int>> pumpScreen(
    WidgetTester tester, {
    LevelDefinition? level,
    Size size = const Size(1080, 2400),
    double textScale = 1,
    bool failSaves = false,
    bool reduceMotion = false,
  }) async {
    final completions = <int>[];
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(
          (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: reduceMotion),
            child: MediaQuery.withClampedTextScaling(
              minScaleFactor: textScale,
              maxScaleFactor: textScale,
              child: child!,
            ),
          ),
        ),
        home: GameScreen(
          level: level ?? _level(),
          levelNumber: 1,
          levelCount: 9,
          onCompleted: (count) async {
            completions.add(count);
            if (failSaves) {
              throw StateError('storage unavailable');
            }
          },
        ),
      ),
    );
    await tester.pump();
    return completions;
  }

  Future<void> tapCommand(WidgetTester tester, String label) async {
    final button = find.text(label).last;
    // The console scrolls on short screens, so make sure the button is on
    // screen before tapping it.
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
  }

  testWidgets('a hint stays folded until the player asks for it', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(find.text('Hint'), findsOneWidget);
    expect(find.text('Deliver the parcel.'), findsNothing);

    await tester.tap(find.text('Hint'));
    await tester.pumpAndSettle();

    expect(find.text('Deliver the parcel.'), findsOneWidget);
    expect(find.text('Hint'), findsNothing);
  });

  testWidgets('a level that teaches the controls shows its line', (
    tester,
  ) async {
    await pumpScreen(tester, level: _level(pinned: true));

    expect(find.text('Deliver the parcel.'), findsOneWidget);
    expect(find.text('Hint'), findsNothing);
  });

  testWidgets('sitting on a level long enough points at the hint', (
    tester,
  ) async {
    await pumpScreen(tester);
    expect(find.textContaining('Stuck?'), findsNothing);

    await tester.pump(const Duration(minutes: 2));
    expect(find.textContaining('Stuck?'), findsOneWidget);

    // Opening it answers the question, so the pointer stops pointing.
    await tester.tap(find.text('Hint'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Stuck?'), findsNothing);
  });

  testWidgets('runs that do not deliver point at the hint as well', (
    tester,
  ) async {
    await pumpScreen(tester);

    // Three programs that deliver nothing, well inside the two minutes.
    for (var attempt = 0; attempt < 3; attempt++) {
      await tapCommand(tester, 'Forward');
      await tester.tap(find.text('Run'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Clear Main'));
      await tester.pumpAndSettle();
    }

    expect(find.textContaining('Stuck?'), findsOneWidget);
  });

  testWidgets('command buttons use drawn glyphs, not font symbols', (
    tester,
  ) async {
    await pumpScreen(tester);

    // Four allowed commands, each rendered by the vector glyph painter. The
    // previous text symbols (for example U+21B6) have no glyph in Roboto.
    expect(find.byType(CommandGlyph), findsNWidgets(4));
    for (final label in ['Forward', 'Left', 'Right', 'Pick / Drop']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('every allowed slot is visible before it is filled', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(
      find.text('0/6'),
      findsOneWidget,
      reason: 'The hard instruction limit must be readable while empty.',
    );
    // This level has one program, so there is no second row to tell it from
    // and the row carries no name -- which is also why "ОСНОВНАЯ" is not
    // being broken across two lines in a 62-point column.
    expect(find.text('MAIN'), findsNothing);
    expect(semanticsLabel('Slot 5, empty'), findsOneWidget);

    await tapCommand(tester, 'Forward');

    expect(find.text('1/6'), findsOneWidget);
    expect(semanticsLabel('Slot 1, Forward'), findsOneWidget);
  });

  testWidgets('stepping forward and back moves through the program', (
    tester,
  ) async {
    await pumpScreen(tester);
    await tapCommand(tester, 'Pick / Drop');
    await tapCommand(tester, 'Forward');

    expect(find.text('–'), findsOneWidget, reason: 'No prepared run yet.');

    await tester.tap(find.byTooltip('Step forward one instruction'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('1/2'), findsOneWidget);
    expect(semanticsLabel('Slot 1, Pick / Drop, running now'), findsOneWidget);

    await tester.tap(find.byTooltip('Step back one instruction'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('0/2'), findsOneWidget);
  });

  testWidgets('a blocked run names the instruction that failed', (
    tester,
  ) async {
    await pumpScreen(tester, level: _level(walls: {const GridPosition(1, 1)}));
    await tapCommand(tester, 'Pick / Drop');
    await tapCommand(tester, 'Forward');

    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Step forward one instruction'));
      await tester.pump(const Duration(milliseconds: 400));
    }

    expect(
      find.text('Blocked: a wall or the board edge is ahead.'),
      findsOneWidget,
    );
    expect(semanticsLabel('Slot 2, Forward, failed here'), findsOneWidget);
    expect(find.text('Run again'), findsOneWidget);
  });

  testWidgets('finishing by stepping still records the completion once', (
    tester,
  ) async {
    final completions = await pumpScreen(tester);
    await tapCommand(tester, 'Pick / Drop');
    await tapCommand(tester, 'Forward');
    await tapCommand(tester, 'Forward');
    await tapCommand(tester, 'Pick / Drop');

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byTooltip('Step forward one instruction'));
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.pumpAndSettle();

    expect(completions, [4]);
    expect(find.text('Delivery complete'), findsOneWidget);
    expect(find.text('4 commands — the shortest there is.'), findsOneWidget);
  });

  testWidgets('records an improved solve, not only the first one', (
    tester,
  ) async {
    final completions = await pumpScreen(tester);
    // A four-command solve, then the same level solved with a wasted turn
    // removed on a second attempt.
    await tapCommand(tester, 'Pick / Drop');
    await tapCommand(tester, 'Left');
    await tapCommand(tester, 'Right');
    await tapCommand(tester, 'Forward');
    await tapCommand(tester, 'Forward');
    await tapCommand(tester, 'Pick / Drop');
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byTooltip('Step forward one instruction'));
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.pumpAndSettle();
    expect(completions, [6]);

    // Editing invalidates the run; solving it again in four must be recorded.
    await tester.tap(find.byTooltip('Clear Main'));
    await tester.pumpAndSettle();
    await tapCommand(tester, 'Pick / Drop');
    await tapCommand(tester, 'Forward');
    await tapCommand(tester, 'Forward');
    await tapCommand(tester, 'Pick / Drop');

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byTooltip('Step forward one instruction'));
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.pumpAndSettle();

    expect(
      completions,
      [6, 4],
      reason: 'The panel asks for a shorter program; a shorter one must count.',
    );
  });

  testWidgets('a failed save never traps the player on the level', (
    tester,
  ) async {
    await pumpScreen(tester, failSaves: true);
    await tapCommand(tester, 'Pick / Drop');
    await tapCommand(tester, 'Forward');
    await tapCommand(tester, 'Forward');
    await tapCommand(tester, 'Pick / Drop');
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byTooltip('Step forward one instruction'));
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.pumpAndSettle();

    expect(find.text('Saving progress…'), findsNothing);
    expect(
      find.text('Progress could not be saved on this device.'),
      findsOneWidget,
    );
    final doneTapTarget = find.ancestor(
      of: find.text('Done'),
      matching: find.byType(InkWell),
    );
    expect(doneTapTarget, findsOneWidget);
    expect(
      tester.widget<InkWell>(doneTapTarget).onTap,
      isNotNull,
      reason: 'The level is solved even if recording it failed.',
    );
  });

  testWidgets('lays out on a small screen at a large text scale', (
    tester,
  ) async {
    // 360x640dp, the smallest layout the project targets, with accessibility
    // text scaling on. Any overflow paints an error banner and fails here.
    await pumpScreen(tester, size: const Size(1080, 1920), textScale: 1.3);
    await tapCommand(tester, 'Forward');

    expect(tester.takeException(), isNull);
    expect(find.text('Run'), findsOneWidget);
  });

  testWidgets('lays out on a tall 393dp phone', (tester) async {
    await pumpScreen(tester, size: const Size(1179, 2556));
    await tapCommand(tester, 'Forward');

    expect(tester.takeException(), isNull);
    expect(find.text('Run'), findsOneWidget);
  });

  testWidgets('lays out in the 640dp extension and tablet column', (
    tester,
  ) async {
    await pumpScreen(tester, size: const Size(1920, 2880));
    await tapCommand(tester, 'Forward');

    expect(tester.takeException(), isNull);
    expect(find.text('Run'), findsOneWidget);
  });

  BoardFrame boardFrame(WidgetTester tester) {
    final paint = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .firstWhere((widget) => widget.painter is BoardPainter);
    return (paint.painter! as BoardPainter).frame;
  }

  /// Steps onto the second instruction, which moves the robot one cell east.
  Future<void> stepIntoTheMove(WidgetTester tester) async {
    await tapCommand(tester, 'Pick / Drop');
    await tapCommand(tester, 'Forward');
    await tester.tap(find.byTooltip('Step forward one instruction'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byTooltip('Step forward one instruction'));
    // One frame only: no time is allowed for an animation to play.
    await tester.pump();
  }

  testWidgets('the board interpolates a move by default', (tester) async {
    await pumpScreen(tester);
    await stepIntoTheMove(tester);

    expect(
      boardFrame(tester).pose.x,
      lessThan(1),
      reason: 'The robot should still be travelling towards the next cell.',
    );
    expect(boardFrame(tester).moving, isTrue);
    expect(boardFrame(tester).motion, lessThan(1));
  });

  testWidgets('remove-animations makes the board jump between states', (
    tester,
  ) async {
    await pumpScreen(tester, reduceMotion: true);
    await stepIntoTheMove(tester);

    expect(
      boardFrame(tester).pose.x,
      1,
      reason: 'With animations disabled the robot is simply already there.',
    );
    expect(boardFrame(tester).motion, 1);
  });

  test('a collision burst starts inside the board, whatever was hit', () {
    final level = _level();
    final geometry = BoardGeometry.fit(const Size(400, 300), level);

    // Off every edge, and into a wall. The burst centre has to land on the
    // plate in all of them: one drawn outside is clipped away, leaving a
    // stopped run with no visible cause.
    for (final crash in [
      const BoardCrash(from: GridPosition(3, 1), into: GridPosition(4, 1)),
      const BoardCrash(from: GridPosition(0, 1), into: GridPosition(-1, 1)),
      const BoardCrash(from: GridPosition(0, 0), into: GridPosition(0, -1)),
      const BoardCrash(from: GridPosition(0, 2), into: GridPosition(0, 3)),
      const BoardCrash(from: GridPosition(1, 1), into: GridPosition(2, 1)),
    ]) {
      final impact = BoardPainter.collisionImpactPoint(geometry, crash);
      final plate = geometry.plate;
      final reason = 'The mark for $crash must be on the plate.';
      expect(impact.dx, greaterThan(plate.left), reason: reason);
      expect(impact.dx, lessThan(plate.right), reason: reason);
      expect(impact.dy, greaterThan(plate.top), reason: reason);
      expect(impact.dy, lessThan(plate.bottom), reason: reason);
    }
  });

  test('a wall and the board edge are marked the same way', () {
    // The owner's rule: the crash is one scenario, so bricks and the edge of
    // the world must produce the same thing to draw. What makes that true is
    // that the mark is a function of the robot's cell and its heading alone —
    // collisionImpactPoint is not even given the level, so it cannot treat the
    // two differently. This says it in behaviour: same rule, both obstacles.
    final level = _level(walls: {const GridPosition(2, 0)});
    final geometry = BoardGeometry.fit(const Size(400, 300), level);

    final intoWall = BoardPainter.collisionImpactPoint(
      geometry,
      const BoardCrash(from: GridPosition(1, 0), into: GridPosition(2, 0)),
    );
    final offEdge = BoardPainter.collisionImpactPoint(
      geometry,
      const BoardCrash(from: GridPosition(3, 0), into: GridPosition(4, 0)),
    );

    expect(level.walls, contains(const GridPosition(2, 0)));
    expect(level.contains(const GridPosition(4, 0)), isFalse);

    // Each sits just inside the east face of the cell the robot occupied.
    final shifted = intoWall + Offset(geometry.cell * 2, 0);
    expect(shifted.dx, closeTo(offEdge.dx, 0.001));
    expect(shifted.dy, closeTo(offEdge.dy, 0.001));

    // And the heading is what picks the face, not the axis: driving north
    // marks the north face.
    expect(
      BoardPainter.collisionImpactPoint(
        geometry,
        const BoardCrash(from: GridPosition(1, 1), into: GridPosition(1, 0)),
      ).dy,
      lessThan(geometry.cellRect(1, 1).center.dy),
    );
  });

  test('board geometry keeps cells square and inside the widget', () {
    final geometry = BoardGeometry.fit(const Size(300, 500), _level());

    expect(geometry.plate.width / 4, closeTo(geometry.cell, 0.001));
    expect(geometry.plate.height / 3, closeTo(geometry.cell, 0.001));
    expect(geometry.plate.left, greaterThanOrEqualTo(0));
    expect(geometry.plate.right, lessThanOrEqualTo(300));
    expect(geometry.plate.top, greaterThanOrEqualTo(0));
    expect(geometry.plate.bottom, lessThanOrEqualTo(500));
    expect(geometry.cellRect(0, 0).width, geometry.cellRect(3, 2).width);
  });
}
