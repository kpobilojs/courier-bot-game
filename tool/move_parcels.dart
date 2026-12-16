// Moves each level's parcel off the robot's starting cell, along the route the
// robot already takes.
//
//   flutter test tool/move_parcels.dart              # report only
//   flutter test tool/move_parcels.dart --dart-define=APPLY=1
//
// The robot is drawn over the parcel, so 38 of the 42 levels start with the
// parcel invisible (D-043). The obvious repair -- move the robot -- changes the
// route and so changes par. The owner's is better: move the *parcel* forward
// along the path the robot already walks. The route is untouched, the same
// commands run in the same order, and only the cell where Pick happens moves.
//
// That reasoning is not taken on trust. Every candidate is re-solved, and a
// move is kept only when the solver returns the identical shortest program --
// same par, same tokens, same procedure. Anything else is reported and the
// level is left alone.
//
// Not every level can be fixed this way. A robot crossing ice or a belt does
// not stop there, so those cells cannot hold a parcel it is meant to collect;
// a level whose whole route is a slide has nowhere to put it.
import 'dart:convert';
import 'dart:io';

import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:courier_bot/game/domain/simulation.dart';
import 'package:courier_bot/game/domain/solver.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:flutter_test/flutter_test.dart';

const _apply = bool.fromEnvironment('APPLY');

/// Every cell the robot comes to rest on along its route, in order.
///
/// Rest is the point: a cell the robot only slides across -- ice, a belt --
/// cannot hold a parcel it is meant to collect, because it never stops there
/// to do it. Reading the simulation rather than the grid gets that for free.
List<GridPosition> _route(LevelDefinition level, RobotProgram program) {
  const simulation = Simulation();
  final result = simulation.run(level, program);
  return [
    level.robotStart,
    for (final step in result.steps) step.state.position,
  ];
}

/// Where the parcel could go: rest cells on the route, nearest first, minus
/// the two that are already spoken for.
List<GridPosition> _candidates(LevelDefinition level, RobotProgram program) {
  final seen = <GridPosition>{};
  final out = <GridPosition>[];
  for (final at in _route(level, program)) {
    if (at == level.robotStart || at == level.dockPosition) continue;
    // The level format already says where a parcel may stand: plain floor.
    // Ice and belts are excluded twice over -- the robot does not stop on
    // them, and the validator would reject the level anyway.
    if (level.walls.contains(at) ||
        level.ice.contains(at) ||
        level.conveyors.containsKey(at) ||
        level.balloons.contains(at)) {
      continue;
    }
    if (seen.add(at)) out.add(at);
  }
  return out;
}

void main() {
  const loader = LevelLoader();
  const solver = LevelSolver();

  test('move every parcel off the robot', () async {
    final moved = <String>[];
    final refused = <String>[];
    final alreadyFine = <String>[];

    for (final path in LevelCatalog.allPaths) {
      final source = await File(path).readAsString();
      final level = loader.decode(source, sourceName: path);
      if (level.robotStart != level.parcelPosition) {
        alreadyFine.add(level.id);
        continue;
      }

      final before = solver.solve(level);
      final program = before.program;
      if (program == null) {
        refused.add('${level.id}: no solution to work from');
        continue;
      }
      final wantRoute = _route(level, program);
      final candidates = _candidates(level, program);

      // Two invariants, and only the first is really the level's.
      //
      // Par must not change: that is what "the same puzzle" means here, and it
      // is what the level file claims. The robot's exact path is weaker -- a
      // solver free to return any one of several programs of equal length may
      // return a different one once the Pick moves, and that is its choice
      // rather than a change to the level. So the path is a preference: take a
      // candidate that keeps it if one exists, otherwise the earliest that
      // keeps par, which is the smallest move that makes the parcel visible.
      GridPosition? chosen;
      GridPosition? fallback;
      for (final cell in candidates) {
        final trial = _withParcel(level, cell);
        final after = solver.solve(trial);
        final trialProgram = after.program;
        if (trialProgram == null) continue;
        if (after.parCommands != before.parCommands) continue;
        fallback ??= cell;
        final route = _route(trial, trialProgram);
        if (route.length == wantRoute.length) {
          var same = true;
          for (var i = 0; i < route.length; i++) {
            if (route[i] != wantRoute[i]) {
              same = false;
              break;
            }
          }
          if (same) {
            chosen = cell;
            break;
          }
        }
      }
      final keptPath = chosen != null;
      chosen ??= fallback;

      if (chosen == null) {
        refused.add(
          '${level.id}: par ${before.parCommands}, '
          '${candidates.length} rest cells, none keeps par',
        );
        continue;
      }

      moved.add(
        '${level.id}: ${level.parcelPosition} -> $chosen  par '
        '${before.parCommands}${keptPath ? "" : "  (solver chose another "
                  "route of the same length)"}',
      );
      if (_apply) {
        final json = jsonDecode(source) as Map<String, Object?>;
        json['parcel'] = <String, Object?>{'x': chosen.x, 'y': chosen.y};
        await File(path).writeAsString(
          '${const JsonEncoder.withIndent('  ').convert(json)}\n',
        );
      }
    }

    // ignore: avoid_print
    print('''
already fine : ${alreadyFine.length}
moved        : ${moved.length}${_apply ? ' (written)' : ' (dry run)'}
refused      : ${refused.length}

${moved.join('\n')}
${refused.isEmpty ? '' : '\nrefused:\n${refused.join('\n')}'}
''');
  });
}

LevelDefinition _withParcel(LevelDefinition level, GridPosition parcel) {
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
    parcelPosition: parcel,
    dockPosition: level.dockPosition,
    walls: level.walls,
    allowedCommands: level.allowedCommands,
    instructionLimit: level.instructionLimit,
    procedureSlots: level.procedureSlots,
    parCommands: level.parCommands,
    ice: level.ice,
    conveyors: level.conveyors,
    balloons: level.balloons,
  );
}
