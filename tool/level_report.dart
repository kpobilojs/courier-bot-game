// Reports what the solver knows about every bundled level.
//
//   flutter test tool/level_report.dart
//
// Beyond par, it answers the question a level designer actually has: does this
// level force the mechanic it exists to teach? A level that is just as short
// without its procedure, or without its ice, is a level whose lesson is
// optional — which is how two of the first nine shipped broken.
import 'dart:io';

import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:courier_bot/game/domain/solver.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:flutter_test/flutter_test.dart';

LevelDefinition _copy(
  LevelDefinition level, {
  bool dropProcedure = false,
  bool dropIce = false,
  bool dropConveyors = false,
  bool dropBalloons = false,
  bool sealBalloons = false,
}) {
  return LevelDefinition(
    schemaVersion: level.schemaVersion,
    id: level.id,
    packId: level.packId,
    title: level.title,
    instruction: level.instruction,
    width: level.width,
    height: level.height,
    robotStart: level.robotStart,
    robotDirection: level.robotDirection,
    parcelPosition: level.parcelPosition,
    dockPosition: level.dockPosition,
    walls: sealBalloons ? {...level.walls, ...level.balloons} : level.walls,
    ice: dropIce ? const {} : level.ice,
    conveyors: dropConveyors ? const {} : level.conveyors,
    balloons: dropBalloons || sealBalloons ? const {} : level.balloons,
    allowedCommands: dropProcedure
        ? {
            for (final command in level.allowedCommands)
              if (command != RobotCommand.procedure1) command,
          }
        : level.allowedCommands,
    instructionLimit: level.instructionLimit,
    procedureSlots: dropProcedure ? 0 : level.procedureSlots,
    // The variant only has to be a legal board for the solver; its declared
    // par is meaningless here, and the original's may no longer fit.
    parCommands: 1,
  );
}

String _render(RobotProgram program) {
  String section(List<RobotCommand> commands) =>
      commands.map((command) => command.symbol).join(' ');
  if (program.procedure1.isEmpty) {
    return section(program.main);
  }
  return '${section(program.main)}   |   P1: ${section(program.procedure1)}';
}

void main() {
  const loader = LevelLoader();
  const solver = LevelSolver();

  test('report every bundled level', () async {
    for (final path in LevelCatalog.allPaths) {
      final level = loader.decode(
        await File(path).readAsString(),
        sourceName: path,
      );
      final report = solver.solve(level);
      final par = report.parCommands;
      final notes = <String>[];

      if (par == null) {
        notes.add('NO SOLUTION (${report.status.name})');
      } else if (par != level.parCommands) {
        notes.add('declared par ${level.parCommands}, shortest is $par');
      }

      if (level.procedureEnabled) {
        final without = solver.solve(_copy(level, dropProcedure: true));
        notes.add(
          without.solved
              ? 'procedure OPTIONAL: ${without.parCommands} without it'
              : 'procedure forced',
        );
      }
      if (level.ice.isNotEmpty) {
        final without = solver.solve(_copy(level, dropIce: true));
        notes.add(
          !without.solved
              ? 'ice forced'
              : without.parCommands! <= par!
              ? 'ice POINTLESS: ${without.parCommands} on bare floor'
              : 'ice saves ${without.parCommands! - par} commands',
        );
      }
      if (level.conveyors.isNotEmpty) {
        final without = solver.solve(_copy(level, dropConveyors: true));
        notes.add(
          !without.solved
              ? 'belts forced'
              : without.parCommands! <= par!
              ? 'belts POINTLESS: ${without.parCommands} on bare floor'
              : 'belts save ${without.parCommands! - par} commands',
        );
      }

      if (level.balloons.isNotEmpty) {
        // A balloon is an obstacle, not a tool, so removing it always helps.
        // The question that matters is whether it is the only way through:
        // seal it into a solid wall and see whether the level survives.
        final sealed = solver.solve(_copy(level, sealBalloons: true));
        notes.add(
          !sealed.solved
              ? 'balloons forced'
              : sealed.parCommands! <= par!
              ? 'balloons POINTLESS: ${sealed.parCommands} going round'
              : 'balloons save ${sealed.parCommands! - par} over going round',
        );
      }

      stdout.writeln(
        '${level.id}  ${level.width}x${level.height}  '
        'limit ${level.instructionLimit}/${level.procedureSlots}  '
        'par ${par ?? "-"}  ${notes.join("; ")}',
      );
      if (report.program != null) {
        stdout.writeln('    ${_render(report.program!)}');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
