import 'dart:io';

import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/solver.dart';
import 'package:courier_bot/game/presentation/board_decor.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a position is the catalogue order, not the id', () {
    // "Everything you have" is a compression puzzle -- nine slots for a
    // thirteen-command route -- and it used to be level 14, between two levels
    // that ask far less. The owner moved it to 29, where the difficulty fits
    // and where the review invitation that follows it lands after a real win
    // (D-052).
    //
    // Its id stayed starter-014, because progress is keyed by id: renaming the
    // file to match the new position would erase every record of solving it.
    // So this test exists to say the two are allowed to disagree, and to catch
    // anybody who "fixes" the ordering back into id order.
    final order = LevelCatalog.allPaths
        .map((path) => path.split('/').last.replaceAll('.json', ''))
        .toList();

    expect(order[28], 'starter-014', reason: 'it is level 29 now');
    expect(order[13], 'starter-015', reason: 'level 14 is the one after it');
    expect(order[29], 'starter-030');
  });

  const loader = LevelLoader();
  const solver = LevelSolver();

  // There is no hand-written reference solution list any more. It existed
  // to prove a solution was possible, which the solver now proves better
  // and without a second copy of the answers to keep in step — and a list
  // that drifts out of step is worse than none, because it still looks
  // authoritative.

  test('no bundled level puts decoration on a turntable', () async {
    // The rule lives in BoardDecor, and the unit tests hold it there. This
    // asks the shipped catalogue, because the rule was written before
    // turntables existed and every level that has one is content that went in
    // afterwards: a disc with a spider on it reads as a mechanic.
    for (final path in LevelCatalog.allPaths) {
      final level = loader.decode(
        await File(path).readAsString(),
        sourceName: path,
      );
      if (level.turntables.isEmpty) continue;
      for (final item in BoardDecor.forLevel(level).items) {
        expect(
          level.turntables.containsKey(item.cell),
          isFalse,
          reason:
              '${level.id} has ${item.kind.name} on the disc at ${item.cell}',
        );
      }
    }
  });

  test('every bundled level is solvable at exactly its declared par', () async {
    final levels = <LevelDefinition>[];
    final shortest = <String, SolverReport>{};

    for (final path in LevelCatalog.allPaths) {
      final source = await File(path).readAsString();
      final level = loader.decode(source, sourceName: path);
      levels.add(level);

      // Par is a claim the game makes to the player on every completion
      // screen, so it is verified by search rather than by counting the
      // reference solution, which only proves that solution is possible.
      final report = solver.solve(level);
      shortest[level.id] = report;
      expect(
        report.status,
        SolverStatus.solved,
        reason: '${level.id} must be solvable within its own limits',
      );
      expect(
        report.parCommands,
        level.parCommands,
        reason:
            '${level.id} declares par ${level.parCommands} but the shortest '
            'program is ${report.parCommands}: '
            '${report.program!.main.map((c) => c.symbol).join(" ")}'
            '${report.program!.procedure1.isEmpty ? "" : " | P1: "
                      "${report.program!.procedure1.map((c) => c.symbol).join(" ")}"}',
      );

      // A slot the best solution cannot use is a lie the board tells: the
      // player reads the row length as the shape of the answer, spends the
      // level trying to fill it, and finishes at par with a gap left over.
      // Every limit is therefore exactly what the shortest program needs.
      final program = report.program!;
      expect(
        program.main.length,
        level.instructionLimit,
        reason:
            '${level.id} offers ${level.instructionLimit} MAIN slots but its '
            'shortest program uses ${program.main.length}. Tighten the limit '
            'or make the extra slot earn its place.',
      );
      expect(
        program.procedure1.length,
        level.procedureSlots,
        reason:
            '${level.id} offers ${level.procedureSlots} P1 slots but its '
            'shortest program uses ${program.procedure1.length}. Tighten the '
            'limit or make the extra slot earn its place.',
      );
    }

    final catalog = LevelCatalog(levels);
    expect(catalog.length, LevelCatalog.allPaths.length);
    expect(
      catalog.levels.map((level) => level.id).toSet().length,
      catalog.length,
    );
    expect(
      catalog.levels
          .take(2)
          .where((level) => level.robotStart == level.parcelPosition),
      isEmpty,
      reason: 'The first two tutorial parcels must be visible at start.',
    );
    expect(
      catalog[1].instruction,
      contains('drop the parcel at the green delivery point'),
      reason: 'The second tutorial must state the delivery action clearly.',
    );
    // The pack boundary. Nothing currently builds the starter pack on its own
    // (D-023: the extension ships everything free and accrual decides what is
    // open), but the split still has to describe something coherent, because
    // the day a build must physically exclude paid levels it is what will be
    // used: the free side has to contain the procedure — the moment the game
    // stops being a maze and becomes programming — and not the mechanics
    // anyone would be asked to pay for.
    final free = catalog.levels.where((level) => level.packId == 'starter');
    final paid = catalog.levels.where((level) => level.packId == 'depot');

    // Thirteen, not fourteen: "Everything you have" was the fourteenth and is
    // now level 29 (the owner moved it -- it is a compression puzzle standing
    // between two levels that are not). The free side still ends on a
    // procedure level, which is the part that matters here.
    expect(free, hasLength(13));
    expect(paid, isNotEmpty);
    expect(
      free.where((level) => level.procedureEnabled),
      isNotEmpty,
      reason: 'A demo that ends before the procedure has nothing to sell.',
    );
    expect(
      free.where((level) => level.hasTerrain || level.balloons.isNotEmpty),
      isEmpty,
      reason: 'Terrain and panels are what the unlock buys.',
    );
    expect(
      catalog.levels.take(13).every((level) => level.packId == 'starter'),
      isTrue,
      reason: 'The demo has to be the first levels, not a selection.',
    );

    expect(catalog.levels.any((level) => level.procedureEnabled), isTrue);
    expect(
      catalog.levels.where((level) => level.procedureEnabled).length,
      greaterThanOrEqualTo(6),
    );

    // A level that teaches a mechanic must need it. Two of the first nine
    // shipped solvable without the procedure they were built around, which
    // means a player could beat them, score under par, and learn nothing.
    //
    // Needing it means the solver proves the stripped board unsolvable. A
    // search that runs out of budget has proved nothing either way, so it
    // fails here rather than passing as "not solved".
    void expectNeeds(LevelDefinition stripped, String reason) {
      expect(
        solver.solve(stripped).status,
        SolverStatus.unsolvable,
        reason: reason,
      );
    }

    for (final level in catalog.levels) {
      // Every question below is asked of a copy, so the copy has to be the
      // level with one thing taken away and nothing else. It used to drop
      // every turntable without saying so: levels 45 to 50 were never asked
      // whether they need theirs, and the ice question for 49 and the
      // procedure question for 50 were answered about a different board.
      // With nothing taken away it must solve exactly as the level does, so a
      // field the copy forgets fails here on any level that depends on it.
      expect(
        _shape(solver.solve(_without(level))),
        _shape(shortest[level.id]!),
        reason:
            '_without(${level.id}) with nothing removed plays differently '
            'from ${level.id}: it has left out a field, and every check below '
            'would be about a board that is not in the game.',
      );
      if (level.procedureEnabled) {
        expectNeeds(
          _without(level, procedure: true),
          '${level.id} offers a procedure but can be solved without one, '
          'so its lesson is optional.',
        );
      }
      if (level.ice.isNotEmpty) {
        expectNeeds(
          _without(level, ice: true),
          '${level.id} would still be solvable on bare floor, so its '
          'ice is decoration.',
        );
      }
      if (level.conveyors.isNotEmpty) {
        expectNeeds(
          _without(level, conveyors: true),
          '${level.id} would still be solvable without its belts.',
        );
      }
      if (level.balloons.isNotEmpty) {
        // A panel is an obstacle rather than a tool, so removing it always
        // helps. The question is whether it is the only way through: seal it
        // into a solid wall and the level must stop being solvable.
        expectNeeds(
          _without(level, sealBalloons: true),
          '${level.id} can be finished without going through its '
          'balloon, so the balloon is scenery.',
        );
      }
      if (level.hasTurntables) {
        // Plain floor where each turntable was. On a level that also allows
        // turn commands, which every turntable level so far does, this asks
        // whether the slots leave room to turn by hand instead of riding the
        // plate.
        expectNeeds(
          _without(level, turntables: true),
          '${level.id} would still be solvable with plain floor where its '
          'turntables are, so they are a shortcut rather than the lesson.',
        );
      }
    }
  });
}

/// What the solver found, as one comparable string: the status, and the
/// shortest program when there is one.
String _shape(SolverReport report) {
  String symbols(List<RobotCommand> commands) =>
      commands.map((command) => command.symbol).join(' ');
  final program = report.program;
  return program == null
      ? report.status.name
      : '${report.status.name}: ${symbols(program.main)} | '
            'P1: ${symbols(program.procedure1)}';
}

/// The same level with one mechanic taken away, used to ask whether the level
/// actually needs it.
///
/// Every constructor argument is passed, including the ones the solver never
/// reads. An argument left out does not fail: it quietly takes its default, and
/// for a cell kind the default is none at all. That is how this helper came to
/// strip turntables from every level it copied.
LevelDefinition _without(
  LevelDefinition level, {
  bool procedure = false,
  bool ice = false,
  bool conveyors = false,
  bool sealBalloons = false,
  bool turntables = false,
}) {
  return LevelDefinition(
    schemaVersion: level.schemaVersion,
    id: level.id,
    packId: level.packId,
    title: level.title,
    instruction: level.instruction,
    instructionPinned: level.instructionPinned,
    width: level.width,
    height: level.height,
    robotStart: level.robotStart,
    robotDirection: level.robotDirection,
    parcelPosition: level.parcelPosition,
    dockPosition: level.dockPosition,
    walls: sealBalloons ? {...level.walls, ...level.balloons} : level.walls,
    balloons: sealBalloons ? const {} : level.balloons,
    ice: ice ? const {} : level.ice,
    conveyors: conveyors ? const {} : level.conveyors,
    turntables: turntables ? const {} : level.turntables,
    allowedCommands: procedure
        ? {
            for (final command in level.allowedCommands)
              if (command != RobotCommand.procedure1) command,
          }
        : level.allowedCommands,
    instructionLimit: level.instructionLimit,
    procedureSlots: procedure ? 0 : level.procedureSlots,
    // Par is irrelevant to the question being asked, and the original may no
    // longer fit once slots are removed.
    parCommands: 1,
    // Presentation only, and legal on every copy: a demo never calls the
    // procedure and always fits the main strip, which no removal changes.
    demo: level.demo,
  );
}
