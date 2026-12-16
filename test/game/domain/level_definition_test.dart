import 'dart:convert';

import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses schema v2 slot and procedure constraints', () {
    final json =
        jsonDecode('''
      {
        "schemaVersion": 2,
        "id": "starter-004",
        "packId": "starter",
        "title": "Reusable route",
        "instruction": "Use Procedure 1.",
        "width": 7,
        "height": 3,
        "robot": {"x": 0, "y": 1, "direction": "east"},
        "parcel": {"x": 0, "y": 1},
        "dock": {"x": 6, "y": 1},
        "walls": [],
        "allowedCommands": ["forward", "action", "procedure1"],
        "instructionLimit": 5,
        "procedureSlots": 2,
        "parCommands": 7
      }
    ''')
            as Map<String, dynamic>;

    final level = LevelDefinition.fromJson(json);

    expect(level.id, 'starter-004');
    expect(level.robotDirection, Direction.east);
    expect(level.dockPosition, const GridPosition(6, 1));
    expect(level.allowedCommands, contains(RobotCommand.procedure1));
    expect(level.instructionLimit, 5);
    expect(level.procedureSlots, 2);
    expect(level.procedureEnabled, isTrue);
  });

  test('rejects schema v1 instead of silently reinterpreting it', () {
    expect(() => _level(schemaVersion: 1), throwsFormatException);
  });

  test('requires procedure command and slots to be enabled together', () {
    expect(
      () => _level(
        allowedCommands: {
          RobotCommand.forward,
          RobotCommand.action,
          RobotCommand.procedure1,
        },
      ),
      throwsFormatException,
    );
  });

  test('rejects positions outside the board', () {
    expect(
      () => _level(dockPosition: const GridPosition(3, 3)),
      throwsFormatException,
    );
  });
}

LevelDefinition _level({
  int schemaVersion = 2,
  GridPosition dockPosition = const GridPosition(1, 1),
  Set<RobotCommand> allowedCommands = const {
    RobotCommand.forward,
    RobotCommand.action,
  },
}) {
  return LevelDefinition(
    schemaVersion: schemaVersion,
    id: 'test-level',
    packId: 'test',
    title: 'Test',
    instruction: 'Deliver the parcel.',
    width: 2,
    height: 2,
    robotStart: const GridPosition(0, 0),
    robotDirection: Direction.east,
    parcelPosition: const GridPosition(0, 0),
    dockPosition: dockPosition,
    walls: {},
    allowedCommands: allowedCommands,
    instructionLimit: 3,
    procedureSlots: 0,
    parCommands: 3,
  );
}
