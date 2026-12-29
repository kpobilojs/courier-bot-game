import 'package:flutter/foundation.dart';

import '../levels/level_catalog.dart';
import '../persistence/progress_repository.dart';
import '../persistence/progress_state.dart';

class ProgressionController extends ChangeNotifier {
  ProgressionController._({
    required this.catalog,
    required ProgressRepository repository,
    required ProgressState progress,
  }) : _repository = repository,
       _progress = progress;

  static Future<ProgressionController> create({
    required LevelCatalog catalog,
    required ProgressRepository repository,
  }) async {
    final progress = await repository.load();
    return ProgressionController._(
      catalog: catalog,
      repository: repository,
      progress: progress,
    );
  }

  /// Every level in it is open from the first launch, in any order (D-080):
  /// a player stuck on one can move on and come back. What this tracks is
  /// which of them have been solved.
  final LevelCatalog catalog;
  final ProgressRepository _repository;
  ProgressState _progress;

  ProgressState get progress => _progress;

  bool isCompleted(String levelId) {
    return _progress.completedLevelIds.contains(levelId);
  }

  /// How many daily puzzles have been finished. This is the daily's index:
  /// the next one on offer is the next one never solved.
  int get dailiesSolved => _progress.completedLevelIds
      .where((id) => id.startsWith(_dailyPrefix))
      .length;

  static const _dailyPrefix = 'daily-';

  int? bestCommandCount(String levelId) {
    return _progress.bestCommandCounts[levelId];
  }

  Future<void> completeLevel(String levelId, int commandCount) async {
    if (!catalog.containsId(levelId)) {
      throw ArgumentError.value(levelId, 'levelId', 'is not in the catalog');
    }

    final next = _progress.complete(levelId, commandCount);
    _progress = next;
    notifyListeners();

    try {
      await _repository.save(next);
    } catch (_) {
      // Local persistence is useful but must not invalidate a completed puzzle.
      // Reliability instrumentation can surface storage failures later.
    }
  }
}
