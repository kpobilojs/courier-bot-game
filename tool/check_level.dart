// Checks one or more level files against the game's own rules.
//
//   flutter test tool/check_level.dart --dart-define=LEVELS=path[,path...]
//
// Prints, for each file: whether it loads, whether the solver reaches the dock
// at all, the shortest program it can find, and how that compares with the
// level's declared instructionLimit and parCommands. This is the loop a level
// is written in — the numbers in a level file are findings, not choices.
import 'dart:io';

import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:courier_bot/game/domain/solver.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:flutter_test/flutter_test.dart';

const _levels = String.fromEnvironment('LEVELS');

String _render(RobotProgram program) {
  String section(List<RobotCommand> commands) =>
      commands.map((command) => command.symbol).join(' ');
  final main = section(program.main);
  if (program.procedure1.isEmpty) {
    return main;
  }
  return '$main   |   P1: ${section(program.procedure1)}';
}

void main() {
  const loader = LevelLoader();
  const solver = LevelSolver();

  test('check', () async {
    if (_levels.isEmpty) {
      stdout.writeln('CHECK no LEVELS given');
      return;
    }
    for (final path in _levels.split(',')) {
      final file = File(path.trim());
      if (!file.existsSync()) {
        stdout.writeln('CHECK $path MISSING');
        continue;
      }
      try {
        final level = loader.decode(
          await file.readAsString(),
          sourceName: path,
        );
        final report = solver.solve(level);
        final program = report.program;
        final mainUsed = program?.main.length;
        final p1Used = program?.procedure1.length;
        stdout
          ..writeln('CHECK $path')
          ..writeln(
            '  id=${level.id} title="${level.title}" '
            '${level.width}x${level.height} pack=${level.packId} '
            'schema=${level.schemaVersion}',
          )
          ..writeln(
            '  declared limit=${level.instructionLimit} '
            'proc=${level.procedureSlots} par=${level.parCommands}',
          )
          ..writeln(
            '  status=${report.status.name} reachable=${report.reachable} '
            'nodes=${report.nodes}',
          )
          ..writeln(
            '  shortest par=${report.parCommands} '
            'mainSlots=$mainUsed p1Slots=$p1Used',
          )
          ..writeln('  program=${program == null ? '-' : _render(program)}');

        final problems = <String>[];
        if (!report.solved) {
          problems.add('not solvable within its own limits');
        } else {
          if (report.parCommands != level.parCommands) {
            problems.add('parCommands should be ${report.parCommands}');
          }
          if (mainUsed != level.instructionLimit) {
            problems.add(
              'instructionLimit should be $mainUsed '
              '(slots must equal the shortest program, D-026)',
            );
          }
          if (level.procedureSlots > 0 &&
              (p1Used ?? 0) != level.procedureSlots) {
            problems.add('procedureSlots should be ${p1Used ?? 0}');
          }
          if (level.procedureSlots > 0) {
            final without = solver.solve(
              LevelDefinition(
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
                walls: level.walls,
                ice: level.ice,
                conveyors: level.conveyors,
                balloons: level.balloons,
                allowedCommands: {
                  for (final command in level.allowedCommands)
                    if (command != RobotCommand.procedure1) command,
                },
                instructionLimit: level.instructionLimit,
                procedureSlots: 0,
                parCommands: 1,
              ),
            );
            if (without.solved) {
              problems.add('solvable without the procedure it teaches');
            }
          }
        }
        if (level.robotStart == level.parcelPosition) {
          problems.add('starts with the robot on the parcel');
        }
        stdout.writeln(
          problems.isEmpty ? '  OK' : '  PROBLEMS: ${problems.join('; ')}',
        );
      } catch (error) {
        stdout.writeln('CHECK $path REJECTED: $error');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
