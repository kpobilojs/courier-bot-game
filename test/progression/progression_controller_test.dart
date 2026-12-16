import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/persistence/progress_repository.dart';
import 'package:courier_bot/persistence/progress_state.dart';
import 'package:courier_bot/progression/progression_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'levels open by the calendar, not by finishing the one before',
    () async {
      final repository = _MemoryProgressRepository();
      final controller = await ProgressionController.create(
        catalog: LevelCatalog([_level('one'), _level('two'), _level('three')]),
        repository: repository,
        unlockedCount: 2,
      );

      expect(controller.isUnlocked(0), isTrue);
      expect(
        controller.isUnlocked(1),
        isTrue,
        reason: 'A player stuck on the first level must not be walled in.',
      );
      expect(controller.isUnlocked(2), isFalse);
      expect(controller.nextUnlockAt, 2);
    },
  );

  test('a completion is recorded and persisted', () async {
    final repository = _MemoryProgressRepository();
    final controller = await ProgressionController.create(
      catalog: LevelCatalog([_level('one'), _level('two'), _level('three')]),
      repository: repository,
    );

    await controller.completeLevel('one', 3);

    expect(controller.isCompleted('one'), isTrue);
    expect(repository.saved.bestCommandCounts['one'], 3);
  });

  test('the whole catalogue open means nothing left to wait for', () async {
    final controller = await ProgressionController.create(
      catalog: LevelCatalog([_level('one'), _level('two')]),
      repository: _MemoryProgressRepository(),
    );

    expect(controller.isUnlocked(1), isTrue);
    expect(controller.nextUnlockAt, isNull);
  });
}

LevelDefinition _level(String id) {
  return LevelDefinition(
    schemaVersion: 2,
    id: id,
    packId: 'test',
    title: id,
    instruction: 'Test level.',
    width: 2,
    height: 2,
    robotStart: const GridPosition(0, 0),
    robotDirection: Direction.east,
    parcelPosition: const GridPosition(0, 0),
    dockPosition: const GridPosition(1, 0),
    walls: {},
    allowedCommands: {RobotCommand.forward, RobotCommand.action},
    instructionLimit: 3,
    procedureSlots: 0,
    parCommands: 3,
  );
}

class _MemoryProgressRepository implements ProgressRepository {
  ProgressState saved = ProgressState.empty();

  @override
  Future<ProgressState> load() async => saved;

  @override
  Future<void> save(ProgressState progress) async {
    saved = progress;
  }
}
