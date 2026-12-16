import 'package:courier_bot/game/application/game_session.dart';
import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:flutter_test/flutter_test.dart';

/// The demonstration borrows the player's console and then has to give it back
/// exactly as it found it. Anything it leaves behind — a chip, a moved robot,
/// a finished outcome — is the level partly solved for them.
void main() {
  // Robot starts on the parcel, so: pick, forward, drop.
  LevelDefinition levelWith(List<RobotCommand> demo) => LevelDefinition(
    schemaVersion: 2,
    id: 'demo-test',
    packId: 'test',
    title: 'Demo test',
    instruction: 'Deliver the parcel.',
    width: 3,
    height: 3,
    robotStart: const GridPosition(1, 2),
    robotDirection: Direction.north,
    parcelPosition: const GridPosition(1, 2),
    dockPosition: const GridPosition(1, 1),
    walls: {},
    allowedCommands: {
      RobotCommand.forward,
      RobotCommand.left,
      RobotCommand.right,
      RobotCommand.action,
    },
    instructionLimit: 3,
    procedureSlots: 0,
    parCommands: 3,
    demo: demo,
  );

  final worked = [
    RobotCommand.action,
    RobotCommand.forward,
    RobotCommand.action,
  ];

  testWidgets('a finished demonstration leaves the level untouched', (
    tester,
  ) async {
    final session = GameSession(level: levelWith(worked));
    addTearDown(session.dispose);

    expect(session.canPlayDemo, isTrue);
    final done = session.playDemo();
    expect(session.isDemoPlaying, isTrue);

    await tester.pump(const Duration(seconds: 10));
    await done;

    expect(session.isDemoPlaying, isFalse);
    expect(session.demoPressing, isNull);
    expect(session.commandsFor(ProgramSection.main), isEmpty);
    expect(session.outcome, isNull, reason: 'the player has not delivered yet');
    expect(session.visibleState.position, session.level.robotStart);
    expect(session.canEdit, isTrue);
  });

  testWidgets('it fills the strip one command at a time, pressing each key', (
    tester,
  ) async {
    final session = GameSession(level: levelWith(worked));
    addTearDown(session.dispose);

    final done = session.playDemo();
    // Mid-way through the first key's travel: the key is down and its chip
    // has not landed. This is the whole lesson -- a key produces a chip.
    await tester.pump(GameSession.demoKeyDown ~/ 2);
    expect(session.demoPressing, RobotCommand.action);
    expect(session.commandsFor(ProgramSection.main), isEmpty);

    await tester.pump(GameSession.demoKeyDown);
    expect(session.demoPressing, isNull);
    expect(session.commandsFor(ProgramSection.main), [RobotCommand.action]);

    // And the console is not the player's while this happens.
    expect(session.canEdit, isFalse);
    expect(session.canRun, isFalse);

    await tester.pump(const Duration(seconds: 10));
    await done;
  });

  testWidgets('any touch hands the level straight back', (tester) async {
    final session = GameSession(level: levelWith(worked));
    addTearDown(session.dispose);

    final done = session.playDemo();
    await tester.pump(const Duration(milliseconds: 900));
    expect(session.commandsFor(ProgramSection.main), isNotEmpty);

    session.cancelDemo();

    expect(session.isDemoPlaying, isFalse);
    expect(session.demoPressing, isNull);
    expect(session.commandsFor(ProgramSection.main), isEmpty);
    expect(session.canEdit, isTrue);
    expect(session.visibleState.position, session.level.robotStart);

    // The player's own first command works immediately, and the abandoned
    // demonstration does not wake up later and take the console back.
    session.addCommand(ProgramSection.main, RobotCommand.action);
    await tester.pump(const Duration(seconds: 10));
    await done;
    expect(session.commandsFor(ProgramSection.main), [RobotCommand.action]);
    expect(session.isDemoPlaying, isFalse);
  });

  testWidgets('a level with no demo has nothing to play', (tester) async {
    final session = GameSession(level: levelWith(const []));
    addTearDown(session.dispose);

    expect(session.canPlayDemo, isFalse);
    await session.playDemo();
    expect(session.isDemoPlaying, isFalse);
  });

  testWidgets('a started program is never interrupted by a demonstration', (
    tester,
  ) async {
    final session = GameSession(level: levelWith(worked));
    addTearDown(session.dispose);

    session.addCommand(ProgramSection.main, RobotCommand.forward);
    expect(session.canPlayDemo, isFalse);
    await session.playDemo();
    expect(session.commandsFor(ProgramSection.main), [RobotCommand.forward]);
  });
}
