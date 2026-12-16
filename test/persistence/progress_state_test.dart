import 'package:courier_bot/persistence/progress_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('records completion and keeps the best command count', () {
    final progress = ProgressState.empty()
        .complete('starter-001', 6)
        .complete('starter-001', 4)
        .complete('starter-001', 5);

    expect(progress.completedLevelIds, {'starter-001'});
    expect(progress.bestCommandCounts['starter-001'], 4);
  });

  test('round trips through versioned JSON', () {
    final original = ProgressState.empty()
        .complete('starter-001', 4)
        .complete('starter-002', 7);

    final restored = ProgressState.fromJson(original.toJson());

    expect(restored.completedLevelIds, original.completedLevelIds);
    expect(restored.bestCommandCounts, original.bestCommandCounts);
  });
}
