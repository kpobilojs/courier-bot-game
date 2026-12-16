import 'package:courier_bot/game/application/game_session.dart';
import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:courier_bot/game/domain/simulation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final level = LevelDefinition(
    schemaVersion: 2,
    id: 'test-session',
    packId: 'test',
    title: 'Session test',
    instruction: 'Deliver the parcel.',
    width: 5,
    height: 5,
    robotStart: const GridPosition(0, 4),
    robotDirection: Direction.north,
    parcelPosition: const GridPosition(0, 4),
    dockPosition: const GridPosition(2, 2),
    walls: {},
    allowedCommands: RobotCommand.values.toSet(),
    instructionLimit: 7,
    procedureSlots: 2,
    parCommands: 7,
  );

  test(
    'supports editing both programs and enforces their separate slot limits',
    () {
      final session = GameSession(level: level);
      addTearDown(session.dispose);

      session.addCommand(ProgramSection.main, RobotCommand.action);
      session.addCommand(ProgramSection.main, RobotCommand.forward);
      session.addCommand(ProgramSection.main, RobotCommand.right);
      session.replaceCommand(ProgramSection.main, 1, RobotCommand.procedure1);
      session.insertCommand(ProgramSection.main, 1, RobotCommand.forward);
      session.removeCommandAt(ProgramSection.main, 2);
      session.addCommand(ProgramSection.procedure1, RobotCommand.forward);
      session.addCommand(ProgramSection.procedure1, RobotCommand.left);
      session.addCommand(ProgramSection.procedure1, RobotCommand.right);
      session.addCommand(ProgramSection.procedure1, RobotCommand.procedure1);

      expect(session.commandsFor(ProgramSection.main), [
        RobotCommand.action,
        RobotCommand.forward,
        RobotCommand.right,
      ]);
      expect(session.commandsFor(ProgramSection.procedure1), [
        RobotCommand.forward,
        RobotCommand.left,
      ]);
      expect(session.authoredCommandCount, 5);
    },
  );

  test(
    'stop cancels presentation execution without publishing later steps',
    () async {
      final session = GameSession(
        level: level,
        stepDelay: const Duration(milliseconds: 20),
      );
      addTearDown(session.dispose);
      session.addCommand(ProgramSection.main, RobotCommand.action);
      session.addCommand(ProgramSection.main, RobotCommand.forward);

      final run = session.run();
      await Future<void>.delayed(Duration.zero);
      expect(
        session.activeInstruction,
        const InstructionAddress(section: ProgramSection.main, index: 0),
      );

      session.stop();
      final stateAtStop = session.visibleState;

      expect(session.isRunning, isFalse);
      expect(session.wasStopped, isTrue);
      expect(session.isPaused, isTrue);
      expect(
        session.activeInstruction,
        const InstructionAddress(section: ProgramSection.main, index: 0),
        reason: 'Stopping pauses playback and keeps the position visible.',
      );
      expect(await run, isNull);
      expect(session.visibleState, same(stateAtStop));
      expect(session.outcome, isNull);
    },
  );

  test('identifies the authored command that caused a failure', () async {
    final session = GameSession(level: level, stepDelay: Duration.zero);
    addTearDown(session.dispose);
    session.addCommand(ProgramSection.main, RobotCommand.left);
    session.addCommand(ProgramSection.main, RobotCommand.forward);

    final outcome = await session.run();

    expect(outcome, SimulationOutcome.blocked);
    expect(
      session.failedInstruction,
      const InstructionAddress(section: ProgramSection.main, index: 1),
    );
    expect(session.activeInstruction, isNull);
  });

  test('describes whether the parcel is waiting or being carried', () async {
    final session = GameSession(level: level, stepDelay: Duration.zero);
    addTearDown(session.dispose);

    expect(session.parcelStatusText, 'Parcel under robot — not picked up yet.');

    session.addCommand(ProgramSection.main, RobotCommand.action);
    expect(await session.run(), SimulationOutcome.objectiveNotMet);
    expect(session.parcelStatusText, 'Robot is carrying the parcel.');
  });

  test('steps forward and back through the deterministic history', () async {
    final session = GameSession(level: level, stepDelay: Duration.zero);
    addTearDown(session.dispose);
    session.addCommand(ProgramSection.main, RobotCommand.action);
    session.addCommand(ProgramSection.main, RobotCommand.forward);

    expect(session.canStepBack, isFalse);
    expect(session.canStepForward, isTrue);

    session.stepForward();
    expect(session.executedStepCount, 1);
    expect(session.totalStepCount, 2);
    expect(session.visibleState.carryingParcel, isTrue);
    expect(session.outcome, isNull);
    expect(session.isPaused, isTrue);

    session.stepForward();
    expect(session.executedStepCount, 2);
    expect(session.outcome, SimulationOutcome.objectiveNotMet);
    expect(session.canStepForward, isFalse);

    session.stepBack();
    expect(session.visibleState.carryingParcel, isTrue);
    expect(
      session.activeInstruction,
      const InstructionAddress(section: ProgramSection.main, index: 0),
    );
    expect(session.outcome, isNull, reason: 'Rewinding retracts the verdict.');

    session.stepBack();
    expect(session.canStepBack, isFalse);
    expect(session.visibleState.carryingParcel, isFalse);
    expect(session.activeInstruction, isNull);
  });

  test('editing the program discards the prepared playback', () async {
    final session = GameSession(level: level, stepDelay: Duration.zero);
    addTearDown(session.dispose);
    session.addCommand(ProgramSection.main, RobotCommand.action);
    session.stepForward();
    expect(session.isPaused, isTrue);

    session.addCommand(ProgramSection.main, RobotCommand.forward);

    expect(session.isPaused, isFalse);
    expect(session.totalStepCount, 0);
    expect(session.visibleState.carryingParcel, isFalse);
  });

  test('running again after finishing replays from the start', () async {
    final session = GameSession(level: level, stepDelay: Duration.zero);
    addTearDown(session.dispose);
    session.addCommand(ProgramSection.main, RobotCommand.action);

    expect(await session.run(), SimulationOutcome.objectiveNotMet);
    expect(session.executedStepCount, 1);

    final second = session.run();
    await Future<void>.delayed(Duration.zero);
    expect(
      session.executedStepCount,
      1,
      reason: 'Replay restarts at the first instruction.',
    );
    expect(await second, SimulationOutcome.objectiveNotMet);
  });

  test('playback speed scales the step duration but not the result', () async {
    final session = GameSession(
      level: level,
      stepDelay: const Duration(milliseconds: 100),
    );
    addTearDown(session.dispose);

    expect(session.speed, PlaybackSpeed.normal);
    expect(session.stepDuration, const Duration(milliseconds: 100));

    session.setSpeed(PlaybackSpeed.fast);
    expect(session.stepDuration, const Duration(milliseconds: 50));

    session.setSpeed(PlaybackSpeed.slow);
    expect(session.stepDuration, const Duration(milliseconds: 175));
    expect(PlaybackSpeed.fast.next, PlaybackSpeed.slow);
  });

  test('a run publishes the rewind separately from the first step', () async {
    final session = GameSession(level: level, stepDelay: Duration.zero);
    addTearDown(session.dispose);
    session.addCommand(ProgramSection.main, RobotCommand.action);
    session.addCommand(ProgramSection.main, RobotCommand.forward);

    var resets = session.boardResetSerial;
    var steps = session.playbackSerial;
    final coalesced = <String>[];
    session.addListener(() {
      final resetChanged = session.boardResetSerial != resets;
      final stepChanged = session.playbackSerial != steps;
      if (resetChanged && stepChanged) {
        coalesced.add('reset+step');
      }
      resets = session.boardResetSerial;
      steps = session.playbackSerial;
    });

    await session.run();
    await session.run();

    expect(
      coalesced,
      isEmpty,
      reason:
          'A listener that snaps on a rewind would swallow a step published '
          'in the same notification.',
    );
  });

  test('stepping publishes the active instruction before the verdict', () {
    final session = GameSession(level: level, stepDelay: Duration.zero);
    addTearDown(session.dispose);
    session.addCommand(ProgramSection.main, RobotCommand.left);
    session.addCommand(ProgramSection.main, RobotCommand.forward);

    final active = <InstructionAddress?>[];
    session.addListener(() => active.add(session.activeInstruction));

    session.stepForward();
    session.stepForward();

    expect(
      active,
      contains(
        const InstructionAddress(section: ProgramSection.main, index: 1),
      ),
      reason: 'The failing command must be observable while it executes.',
    );
    expect(session.outcome, SimulationOutcome.blocked);
    expect(active.last, isNull);
  });

  test('stopping after the last instruction keeps its outcome', () async {
    final session = GameSession(
      level: level,
      stepDelay: const Duration(milliseconds: 20),
    );
    addTearDown(session.dispose);
    session.addCommand(ProgramSection.main, RobotCommand.action);

    session.addListener(() {
      if (session.isRunning &&
          session.totalStepCount > 0 &&
          session.executedStepCount == session.totalStepCount) {
        session.stop();
      }
    });

    await session.run();

    expect(session.isRunning, isFalse);
    expect(session.wasStopped, isFalse);
    expect(
      session.outcome,
      SimulationOutcome.objectiveNotMet,
      reason: 'The instruction already executed; stopping must not undo it.',
    );
  });

  test(
    'disposing during a run cancels it without notifying after dispose',
    () async {
      final session = GameSession(
        level: level,
        stepDelay: const Duration(milliseconds: 20),
      );
      session.addCommand(ProgramSection.main, RobotCommand.action);
      session.addCommand(ProgramSection.main, RobotCommand.forward);

      final run = session.run();
      await Future<void>.delayed(Duration.zero);
      session.dispose();

      expect(await run, isNull);
    },
  );
}
