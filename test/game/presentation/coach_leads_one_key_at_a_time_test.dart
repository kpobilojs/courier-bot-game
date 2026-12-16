import 'package:courier_bot/game/application/game_session.dart';
import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:flutter_test/flutter_test.dart';

/// The guided first level (D-066).
///
/// Over the session rather than the widget: what has to be right is *which
/// command is allowed next*, and that is a rule, not a rendering. The arrow
/// itself is checked by eye, which is how every real defect in this game's
/// presentation has been found.
void main() {
  LevelDefinition levelWithDemo(List<RobotCommand> demo) => LevelDefinition(
    schemaVersion: 2,
    id: 'test-001',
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
    demo: demo,
  );

  const demo = [
    RobotCommand.forward,
    RobotCommand.action,
    RobotCommand.forward,
    RobotCommand.forward,
    RobotCommand.action,
  ];

  test('it asks for the demo sequence, one command at a time', () {
    final session = GameSession(level: levelWithDemo(demo))..coaching = true;
    addTearDown(session.dispose);

    for (final expected in demo) {
      expect(session.coachCommand, expected);
      expect(session.coachWantsRun, isFalse);
      session.addCommand(ProgramSection.main, expected);
    }

    expect(session.coachCommand, isNull);
    expect(
      session.coachWantsRun,
      isTrue,
      reason: 'the last step is to press Run',
    );
  });

  test('a command the lesson did not ask for is refused', () {
    final session = GameSession(level: levelWithDemo(demo))..coaching = true;
    addTearDown(session.dispose);

    // `action` is the second step, not the first.
    session.addCommand(ProgramSection.main, RobotCommand.action);
    expect(session.commandsFor(ProgramSection.main), isEmpty);
    expect(session.coachCommand, RobotCommand.forward);
  });

  test('clearing the strip walks the lesson back with it', () {
    // The step is derived from the program rather than counted separately, so
    // there is no second copy of "how far are we" to fall out of step.
    final session = GameSession(level: levelWithDemo(demo))..coaching = true;
    addTearDown(session.dispose);

    session.addCommand(ProgramSection.main, RobotCommand.forward);
    session.addCommand(ProgramSection.main, RobotCommand.action);
    expect(session.coachCommand, RobotCommand.forward);

    session.clearCommands(ProgramSection.main);
    expect(session.coachCommand, demo.first);
  });

  test('the lesson ends when the program runs, and does not come back', () {
    final session = GameSession(level: levelWithDemo(demo))..coaching = true;
    addTearDown(session.dispose);

    for (final command in demo) {
      session.addCommand(ProgramSection.main, command);
    }
    session.endCoaching();

    expect(session.isCoaching, isFalse);
    expect(session.coachCommand, isNull);
    expect(session.coachWantsRun, isFalse);

    // And the console is a console again: a command the lesson never asked
    // for is now perfectly allowed.
    session.clearCommands(ProgramSection.main);
    session.addCommand(ProgramSection.main, RobotCommand.action);
    expect(session.commandsFor(ProgramSection.main), [RobotCommand.action]);
  });

  test('a level with no authored demo is never coached', () {
    final session = GameSession(level: levelWithDemo(const []))
      ..coaching = true;
    addTearDown(session.dispose);

    expect(session.isCoaching, isFalse);
    expect(session.coachCommand, isNull);
    session.addCommand(ProgramSection.main, RobotCommand.action);
    expect(session.commandsFor(ProgramSection.main), [RobotCommand.action]);
  });
}
