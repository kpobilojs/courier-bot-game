// Runs the solver over every bundled level and prints the shortest program it
// finds against the level's declared par.
//
//   flutter test tool/solve_levels.dart
//
// It lives outside test/ for the same reason the screenshot tool does: it is a
// content tool, and its run time depends on the levels rather than on the code.
import 'dart:io';

import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:courier_bot/game/domain/solver.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:flutter_test/flutter_test.dart';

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

  test('solve every bundled level', () async {
    for (final path in LevelCatalog.allPaths) {
      final level = loader.decode(
        await File(path).readAsString(),
        sourceName: path,
      );
      final started = DateTime.now();
      final report = solver.solve(level);
      final elapsed = DateTime.now().difference(started).inMilliseconds;
      final par = report.parCommands;
      final verdict = par == null
          ? 'NO SOLUTION (${report.status.name})'
          : par == level.parCommands
          ? 'par ${level.parCommands} OK'
          : 'par ${level.parCommands} -> should be $par';
      final program = report.program;
      final shape = program == null
          ? ''
          : '  uses ${program.main.length}/${level.instructionLimit}'
                '+${program.procedure1.length}/${level.procedureSlots}'
                '${program.main.length < level.instructionLimit || program.procedure1.length < level.procedureSlots ? '  SLACK' : ''}';
      stdout.writeln(
        '${level.id}  limit ${level.instructionLimit}'
        '/${level.procedureSlots}  $verdict$shape'
        '  [${report.nodes} nodes, ${elapsed}ms]',
      );
      if (report.program != null) {
        stdout.writeln('    ${_render(report.program!)}');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 30)));
}
