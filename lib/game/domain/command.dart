enum RobotCommand {
  forward,
  left,
  right,
  action,
  procedure1;

  static RobotCommand parse(String value) {
    return RobotCommand.values.firstWhere(
      (command) => command.name == value,
      orElse: () => throw FormatException('Unknown command: $value'),
    );
  }

  String get symbol => switch (this) {
    RobotCommand.forward => '↑',
    RobotCommand.left => '↶',
    RobotCommand.right => '↷',
    RobotCommand.action => '●',
    RobotCommand.procedure1 => 'P1',
  };
}
