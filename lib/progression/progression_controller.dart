import 'package:flutter/foundation.dart';

import '../levels/level_catalog.dart';
import '../persistence/progress_repository.dart';
import '../persistence/progress_state.dart';

class ProgressionController extends ChangeNotifier {
  ProgressionController._({
    required this.catalog,
    required ProgressRepository repository,
    required ProgressState progress,
    required this.unlockedCount,
  }) : _repository = repository,
       _progress = progress;

  static Future<ProgressionController> create({
    required LevelCatalog catalog,
    required ProgressRepository repository,
    int? unlockedCount,
  }) async {
    final progress = await repository.load();
    return ProgressionController._(
      catalog: catalog,
      repository: repository,
      progress: progress,
      unlockedCount: unlockedCount ?? catalog.length,
    );
  }

  final LevelCatalog catalog;

  /// How many levels are open today. Levels accrue by the calendar rather than
  /// by completion (D-023), so a player stuck on one is not walled in behind
  /// it — they can move on and come back.
  final int unlockedCount;
  final ProgressRepository _repository;
  ProgressState _progress;

  ProgressState get progress => _progress;

  bool isCompleted(String levelId) {
    return _progress.completedLevelIds.contains(levelId);
  }

  bool isUnlocked(int index) {
    if (index < 0 || index >= catalog.length) {
      return false;
    }
    return index < unlockedCount;
  }

  /// The next level that has not been opened yet, or null once the whole
  /// catalogue is open.
  int? get nextUnlockAt =>
      unlockedCount >= catalog.length ? null : unlockedCount;

  /// How many days until [index] opens, or null if it is open already.
  ///
  /// One level accrues per calendar day (D-023), so the level immediately past
  /// the open ones is a day away, the one after it two, and so on. The list
  /// used to tell every locked level it opened tomorrow, which is true of
  /// exactly one of them.
  int? daysUntilUnlock(int index) {
    if (index < 0 || index >= catalog.length || isUnlocked(index)) {
      return null;
    }
    return index - unlockedCount + 1;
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
