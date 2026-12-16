import 'command.dart';

enum ProgramSection { main, procedure1 }

class InstructionAddress {
  const InstructionAddress({required this.section, required this.index});

  final ProgramSection section;
  final int index;

  @override
  bool operator ==(Object other) {
    return other is InstructionAddress &&
        other.section == section &&
        other.index == index;
  }

  @override
  int get hashCode => Object.hash(section, index);
}

class RobotProgram {
  RobotProgram({
    required List<RobotCommand> main,
    List<RobotCommand> procedure1 = const [],
  }) : main = List.unmodifiable(main),
       procedure1 = List.unmodifiable(procedure1);

  final List<RobotCommand> main;
  final List<RobotCommand> procedure1;

  int get authoredCommandCount => main.length + procedure1.length;
  bool get callsProcedure => main.contains(RobotCommand.procedure1);

  List<RobotCommand> commandsFor(ProgramSection section) => switch (section) {
    ProgramSection.main => main,
    ProgramSection.procedure1 => procedure1,
  };
}
