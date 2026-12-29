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

  test('a level can be solved without the ones before it', () async {
    // Every level is open from the first launch (D-080), so a player stuck on
    // one can solve a later one first, and both are kept.
    final repository = _MemoryProgressRepository();
    final controller = await ProgressionController.create(
      catalog: LevelCatalog([_level('one'), _level('two'), _level('three')]),
      repository: repository,
    );

    await controller.completeLevel('three', 3);

    expect(controller.isCompleted('one'), isFalse);
    expect(controller.isCompleted('three'), isTrue);
    expect(repository.saved.completedLevelIds, {'three'});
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
