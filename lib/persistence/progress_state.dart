class ProgressState {
  ProgressState({
    required Set<String> completedLevelIds,
    required Map<String, int> bestCommandCounts,
  }) : completedLevelIds = Set.unmodifiable(completedLevelIds),
       bestCommandCounts = Map.unmodifiable(bestCommandCounts);

  factory ProgressState.empty() {
    return ProgressState(completedLevelIds: {}, bestCommandCounts: {});
  }

  factory ProgressState.fromJson(Map<String, Object?> json) {
    final schemaVersion = json['schemaVersion'];
    if (schemaVersion != 1) {
      throw FormatException('Unsupported progress schema: $schemaVersion');
    }

    final completed = json['completedLevelIds'];
    final best = json['bestCommandCounts'];
    if (completed is! List || best is! Map) {
      throw const FormatException('Invalid progress payload');
    }

    final completedIds = completed.map((value) {
      if (value is! String) {
        throw const FormatException('Completed level IDs must be strings');
      }
      return value;
    }).toSet();

    final bestCounts = <String, int>{};
    for (final entry in best.entries) {
      if (entry.key is! String ||
          entry.value is! int ||
          entry.value as int <= 0) {
        throw const FormatException('Best command counts are invalid');
      }
      bestCounts[entry.key as String] = entry.value as int;
    }

    return ProgressState(
      completedLevelIds: completedIds,
      bestCommandCounts: bestCounts,
    );
  }

  final Set<String> completedLevelIds;
  final Map<String, int> bestCommandCounts;

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': 1,
      'completedLevelIds': completedLevelIds.toList()..sort(),
      'bestCommandCounts': Map<String, int>.from(bestCommandCounts),
    };
  }

  ProgressState complete(String levelId, int commandCount) {
    if (commandCount <= 0) {
      throw ArgumentError.value(
        commandCount,
        'commandCount',
        'must be positive',
      );
    }

    final completed = {...completedLevelIds, levelId};
    final best = Map<String, int>.from(bestCommandCounts);
    final previousBest = best[levelId];
    if (previousBest == null || commandCount < previousBest) {
      best[levelId] = commandCount;
    }

    return ProgressState(completedLevelIds: completed, bestCommandCounts: best);
  }
}
