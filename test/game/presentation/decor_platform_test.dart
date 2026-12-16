// The floor a level draws must be the same on every platform. It is seeded
// from the level id, and a seed that rounds differently in JavaScript gives a
// browser a different board than a phone -- silently, and with the checked-in
// screenshots describing neither.
//
// Run on both:
//   flutter test test/game/presentation/decor_platform_test.dart
//   flutter test --platform chrome test/game/presentation/decor_platform_test.dart
import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/board_decor.dart';
import 'package:flutter_test/flutter_test.dart';

LevelDefinition _level(String id) {
  return LevelDefinition(
    schemaVersion: 2,
    id: id,
    packId: 'starter',
    title: 'Fixture',
    instruction: 'Deliver the parcel.',
    width: 4,
    height: 3,
    robotStart: const GridPosition(0, 1),
    robotDirection: Direction.east,
    parcelPosition: const GridPosition(1, 1),
    dockPosition: const GridPosition(3, 1),
    walls: const {},
    allowedCommands: const {RobotCommand.forward, RobotCommand.action},
    instructionLimit: 5,
    procedureSlots: 0,
    parCommands: 5,
  );
}

String _render(BoardDecor decor) {
  return decor.items
      .map((i) => '${i.kind.name}@${i.cell.x},${i.cell.y}')
      .join(' | ');
}

void main() {
  // These are the values the generator produces, pinned so a change to the
  // sequence has to be a decision. They last moved when the drawn crack was
  // retired -- the floor sheets carry their own now -- which took the kinds
  // from four to three and made the generator deal them instead of drawing
  // each independently. The point is not which floor a level gets
  // but that every platform agrees: this file is meant to be run twice, once
  // on the VM and once with --platform chrome, and the numbers below are the
  // same in both.
  const expected = <String, String>{
    'starter-001': 'bolt@0,0 | paper@1,0',
    'starter-007': 'critter@2,2 | paper@1,0 | bolt@0,2',
    'starter-030': 'critter@0,0 | bolt@0,2',
  };

  test('the same level draws the same floor on every platform', () {
    expected.forEach((id, floor) {
      expect(
        _render(BoardDecor.forLevel(_level(id))),
        floor,
        reason:
            'Decoration for $id differs from the pinned sequence. If this '
            'fails only under --platform chrome, an arithmetic step has '
            'overflowed 53 bits and JavaScript has rounded it away.',
      );
    });
  });
}
