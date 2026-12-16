import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// A full strip must not talk over a run that failed.
///
/// The status line computed "this section is full" first and returned it
/// before it looked at the outcome at all, excluding only `completed`. So
/// every way a run can fail was suppressed while the edited section had no
/// free slot -- which, on a level whose limit is its par, is every moment
/// after the player has finished typing. `tool/shots/04-blocked.png` was a
/// robot nose-first into a brick wall, an impact star, a red slot key, and a
/// console reading "Main is full - edit a slot or free one up".
///
/// Both facts are true at once and the line carries one thing at a time, so
/// this is about which one it carries: the news, then the advice once there is
/// no news left. Nothing is lost by yielding, because every edit clears the
/// outcome, which the last test here walks.

/// Forward, once, into a wall. The limit is one, so the strip is full from the
/// first command the player taps.
LevelDefinition _wall() => LevelDefinition(
  schemaVersion: 2,
  id: 'status-wall',
  packId: 'test',
  title: 'Wall',
  instruction: 'The next forward command hits the wall.',
  width: 4,
  height: 3,
  robotStart: const GridPosition(1, 1),
  robotDirection: Direction.east,
  parcelPosition: const GridPosition(3, 0),
  dockPosition: const GridPosition(3, 2),
  walls: {const GridPosition(2, 1)},
  allowedCommands: const {RobotCommand.forward, RobotCommand.action},
  instructionLimit: 1,
  procedureSlots: 0,
  parCommands: 1,
);

/// Pick / Drop on a tile with nothing on it.
LevelDefinition _emptyHanded() => LevelDefinition(
  schemaVersion: 2,
  id: 'status-empty-handed',
  packId: 'test',
  title: 'Empty handed',
  instruction: 'There is nothing here to pick up.',
  width: 3,
  height: 2,
  robotStart: const GridPosition(0, 0),
  robotDirection: Direction.east,
  parcelPosition: const GridPosition(2, 0),
  dockPosition: const GridPosition(2, 1),
  walls: const {},
  allowedCommands: const {RobotCommand.forward, RobotCommand.action},
  instructionLimit: 1,
  procedureSlots: 0,
  parCommands: 1,
);

/// Ice that slides the robot onto a belt that pushes it back onto the ice.
///
/// Not a ring of belts: `LevelDefinition` rejects one at load time, and only
/// follows belt to belt, so the cycle has to be closed by the ice's own
/// momentum. The robot is never set down and the simulator says so.
LevelDefinition _loop() => LevelDefinition(
  schemaVersion: 3,
  id: 'status-loop',
  packId: 'test',
  title: 'Loop',
  instruction: 'The belt never sets the robot down.',
  width: 3,
  height: 3,
  robotStart: const GridPosition(0, 1),
  robotDirection: Direction.east,
  parcelPosition: const GridPosition(0, 0),
  dockPosition: const GridPosition(0, 2),
  walls: const {},
  ice: {const GridPosition(1, 1)},
  conveyors: {const GridPosition(2, 1): Direction.west},
  allowedCommands: const {RobotCommand.forward, RobotCommand.action},
  instructionLimit: 1,
  procedureSlots: 0,
  parCommands: 1,
);

/// Two legal steps, so the debugger has somewhere to pause between them.
LevelDefinition _twoSteps() => LevelDefinition(
  schemaVersion: 2,
  id: 'status-two-steps',
  packId: 'test',
  title: 'Two steps',
  instruction: 'Walk two squares.',
  width: 4,
  height: 2,
  robotStart: const GridPosition(0, 0),
  robotDirection: Direction.east,
  parcelPosition: const GridPosition(3, 0),
  dockPosition: const GridPosition(3, 1),
  walls: const {},
  allowedCommands: const {RobotCommand.forward, RobotCommand.action},
  instructionLimit: 2,
  procedureSlots: 0,
  parCommands: 2,
);

/// One step that is legal and delivers nothing: the program simply runs out.
LevelDefinition _runsOut() => LevelDefinition(
  schemaVersion: 2,
  id: 'status-runs-out',
  packId: 'test',
  title: 'Runs out',
  instruction: 'One step is not enough.',
  width: 4,
  height: 2,
  robotStart: const GridPosition(0, 0),
  robotDirection: Direction.east,
  parcelPosition: const GridPosition(3, 0),
  dockPosition: const GridPosition(3, 1),
  walls: const {},
  allowedCommands: const {RobotCommand.forward, RobotCommand.action},
  instructionLimit: 1,
  procedureSlots: 0,
  parCommands: 1,
);

/// The guided first level (D-066): the lesson fills the strip itself.
LevelDefinition _guided() => LevelDefinition(
  schemaVersion: 2,
  id: 'status-guided',
  packId: 'test',
  title: 'Guided',
  instruction: 'Deliver the parcel.',
  width: 3,
  height: 4,
  robotStart: const GridPosition(1, 0),
  robotDirection: Direction.south,
  parcelPosition: const GridPosition(1, 1),
  dockPosition: const GridPosition(1, 3),
  walls: const {},
  allowedCommands: const {RobotCommand.forward, RobotCommand.action},
  instructionLimit: 5,
  procedureSlots: 0,
  parCommands: 5,
  demo: const [
    RobotCommand.forward,
    RobotCommand.action,
    RobotCommand.forward,
    RobotCommand.forward,
    RobotCommand.action,
  ],
);

void main() {
  Future<AppLocalizations> open(
    WidgetTester tester,
    LevelDefinition level, {
    bool showDemo = false,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: GameScreen(
          level: level,
          levelNumber: 1,
          levelCount: 50,
          showDemo: showDemo,
          onCompleted: (_) async {},
        ),
      ),
    );
    await tester.pump();
    return AppLocalizations.delegate.load(const Locale('en'));
  }

  Future<void> tapCommand(
    WidgetTester tester,
    String label, [
    int times = 1,
  ]) async {
    for (var i = 0; i < times; i++) {
      final key = find.text(label).last;
      await tester.ensureVisible(key);
      await tester.pump();
      await tester.tap(key);
      await tester.pump();
    }
  }

  Future<void> stepForward(
    WidgetTester tester,
    AppLocalizations text, [
    int times = 1,
  ]) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.byTooltip(text.stepForward));
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.pumpAndSettle();
  }

  /// Each way a run can fail, on a level whose one slot is full the moment the
  /// player has typed the command that fails. `SimulationOutcome` has five
  /// members and the fifth is `completed`, so this is all of them.
  final failures =
      <
        (
          String,
          LevelDefinition,
          String Function(AppLocalizations),
          String Function(AppLocalizations),
        )
      >[
        (
          'a wall',
          _wall(),
          (text) => text.commandForward,
          (text) => text.outcomeBlocked,
        ),
        (
          'nothing to pick up',
          _emptyHanded(),
          (text) => text.commandAction,
          (text) => text.outcomeInvalidAction,
        ),
        (
          'a belt loop',
          _loop(),
          (text) => text.commandForward,
          (text) => text.outcomeCarriedInLoop,
        ),
        (
          'a program that ran out',
          _runsOut(),
          (text) => text.commandForward,
          (text) => text.outcomeObjectiveNotMet,
        ),
      ];

  for (final (name, level, command, verdict) in failures) {
    testWidgets('the line says what failed, not that MAIN is full: $name', (
      tester,
    ) async {
      final text = await open(tester, level);
      await tapCommand(tester, command(text));
      await stepForward(tester, text);

      expect(
        find.text(verdict(text)),
        findsOneWidget,
        reason: 'the run failed and the line has to say how',
      );
      expect(
        find.text(text.sectionFull(text.sectionMain)),
        findsNothing,
        reason: 'the advice talked over the verdict',
      );
    });
  }

  testWidgets('the debugger keeps counting while the strip is full', (
    tester,
  ) async {
    // A verdict is not the only thing a full strip used to swallow. Between
    // two steps there is no outcome yet, only a position, and the player is
    // reading it off this line -- so the same guard stopped the step counter
    // dead on any level whose limit is its par. The rule is news before
    // advice, not outcomes before advice.
    final text = await open(tester, _twoSteps());
    await tapCommand(tester, text.commandForward, 2);
    await stepForward(tester, text);

    expect(find.text(text.statusPausedOnStep(1, 2)), findsOneWidget);
    expect(find.text(text.sectionFull(text.sectionMain)), findsNothing);
  });

  testWidgets('with no run to report, a full MAIN still says so', (
    tester,
  ) async {
    // The other half of the rule: the advice is not deleted, it is queued
    // behind the news. Here there is none -- the player has filled the strip
    // and not run it -- so the line is the advice.
    final text = await open(tester, _wall());
    await tapCommand(tester, text.commandForward);

    expect(find.text(text.sectionFull(text.sectionMain)), findsOneWidget);
    expect(find.text(text.statusReady), findsNothing);
  });

  testWidgets('editing a slot hands the line back to the advice', (
    tester,
  ) async {
    // What makes the precedence cost nothing: an edit clears the outcome, so
    // the moment the player acts on a failure the advice is there again --
    // and this is the one route to an edit on a strip with no free slot.
    final text = await open(tester, _wall());
    await tapCommand(tester, text.commandForward);
    await stepForward(tester, text);
    expect(find.text(text.outcomeBlocked), findsOneWidget);

    await tester.tap(find.byTooltip(text.slotStoppedHere(text.commandForward)));
    await tester.pumpAndSettle();
    await tester.tap(
      find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.text(text.commandForward),
          )
          .first,
    );
    await tester.pumpAndSettle();

    expect(
      find.text(text.sectionFull(text.sectionMain)),
      findsOneWidget,
      reason: 'the strip is still full and there is nothing else to say',
    );
    expect(find.text(text.outcomeBlocked), findsNothing);
  });

  testWidgets('the lesson still asks for Run on a strip it filled itself', (
    tester,
  ) async {
    // D-066. At the end of the guided level the strip is full because the
    // lesson filled it correctly, and the arrow is on Run. The advice is not
    // shown there, and this change must not bring it back: `coachWantsRun`
    // is its own clause and is checked last, after the precedence above.
    final text = await open(tester, _guided(), showDemo: true);
    for (final command in [
      text.commandForward,
      text.commandAction,
      text.commandForward,
      text.commandForward,
      text.commandAction,
    ]) {
      await tapCommand(tester, command);
    }

    expect(find.text(text.sectionFull(text.sectionMain)), findsNothing);
    expect(find.text(text.statusReady), findsOneWidget);
  });
}
