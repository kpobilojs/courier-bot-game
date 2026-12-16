import 'dart:io';

import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:courier_bot/game/domain/simulation.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:flutter_test/flutter_test.dart';

/// A demonstration is the one program in the game the player never writes, so
/// nothing else would catch it rotting. Move a dock, and the lesson quietly
/// becomes a robot failing in front of a first-time player.
void main() {
  const loader = LevelLoader();
  const simulation = Simulation();

  Future<List<LevelDefinition>> catalogue() async {
    final levels = <LevelDefinition>[];
    for (final path in LevelCatalog.allPaths) {
      levels.add(
        loader.decode(await File(path).readAsString(), sourceName: path),
      );
    }
    return levels;
  }

  test('every authored demo delivers the parcel', () async {
    for (final level in await catalogue()) {
      if (level.demo.isEmpty) {
        continue;
      }
      final result = simulation.run(
        level,
        RobotProgram(main: level.demo, procedure1: const []),
      );
      expect(
        result.outcome,
        SimulationOutcome.completed,
        reason:
            '${level.id} demonstrates '
            '${level.demo.map((c) => c.symbol).join(" ")} and that program '
            'ends in ${result.outcome.name}',
      );
    }
  });

  test('the first level demonstrates itself', () async {
    final levels = await catalogue();
    final first = levels.first;
    expect(
      first.demo,
      isNotEmpty,
      reason:
          'Two non-programmers stalled on the opening level for want of a '
          'worked example. If this is deliberately removed, remove the test '
          'and say why.',
    );
  });

  test(
    'a demo survives the quarter turn the board may be presented at',
    () async {
      for (final level in await catalogue()) {
        if (level.demo.isEmpty) {
          continue;
        }
        final turned = level.turnedClockwise();
        expect(turned.demo, level.demo);
        final result = simulation.run(
          turned,
          RobotProgram(main: turned.demo, procedure1: const []),
        );
        expect(
          result.outcome,
          SimulationOutcome.completed,
          reason: '${level.id} turned clockwise no longer demonstrates itself',
        );
      }
    },
  );
}
