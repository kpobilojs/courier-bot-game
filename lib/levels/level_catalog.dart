import '../game/domain/level_definition.dart';

class LevelCatalog {
  LevelCatalog(List<LevelDefinition> levels)
    : levels = List.unmodifiable(levels) {
    if (levels.isEmpty) {
      throw const FormatException('Level catalog must not be empty');
    }
    final ids = levels.map((level) => level.id).toSet();
    if (ids.length != levels.length) {
      throw const FormatException('Level IDs must be unique');
    }
  }

  /// Which edition this build is. The demo carries the starter pack only,
  /// and carries it *physically*: web assets are downloadable, so a paid level
  /// bundled and merely hidden would be a published paid level (D-021).
  static const edition = String.fromEnvironment(
    'COURIER_EDITION',
    defaultValue: 'full',
  );

  static bool get isDemo => edition == 'demo';

  static const _starterPaths = <String>[
    'assets/levels/starter/starter-001.json',
    'assets/levels/starter/starter-002.json',
    'assets/levels/starter/starter-003.json',
    'assets/levels/starter/starter-004.json',
    'assets/levels/starter/starter-005.json',
    'assets/levels/starter/starter-006.json',
    'assets/levels/starter/starter-007.json',
    'assets/levels/starter/starter-008.json',
    'assets/levels/starter/starter-009.json',
    'assets/levels/starter/starter-010.json',
    'assets/levels/starter/starter-011.json',
    'assets/levels/starter/starter-012.json',
    'assets/levels/starter/starter-013.json',
  ];

  static const _depotPaths = <String>[
    'assets/levels/depot/starter-015.json',
    'assets/levels/depot/starter-016.json',
    'assets/levels/depot/starter-017.json',
    'assets/levels/depot/starter-018.json',
    'assets/levels/depot/starter-019.json',
    'assets/levels/depot/starter-020.json',
    'assets/levels/depot/starter-021.json',
    'assets/levels/depot/starter-022.json',
    'assets/levels/depot/starter-023.json',
    'assets/levels/depot/starter-024.json',
    'assets/levels/depot/starter-025.json',
    'assets/levels/depot/starter-026.json',
    'assets/levels/depot/starter-027.json',
    'assets/levels/depot/starter-028.json',
    'assets/levels/depot/starter-029.json',
    // Level 29. It was level 14, and it is a compression puzzle -- nine slots
    // for a thirteen-command route -- sitting between two levels that are not.
    // Moved here by the owner both because it is out of step where it was and
    // because a hard level solved is the right moment to ask for a review,
    // which is the invitation that follows it (D-052).
    //
    // The id is untouched: progress is keyed by it, so renaming the file to
    // match its new position would erase everybody's record of solving it.
    'assets/levels/depot/starter-014.json',
    'assets/levels/depot/starter-030.json',
    'assets/levels/depot/starter-031.json',
    'assets/levels/depot/starter-032.json',
    'assets/levels/depot/starter-033.json',
    'assets/levels/depot/starter-034.json',
    'assets/levels/depot/starter-035.json',
    'assets/levels/depot/starter-036.json',
    'assets/levels/depot/starter-037.json',
    'assets/levels/depot/starter-038.json',
    'assets/levels/depot/starter-039.json',
    'assets/levels/depot/starter-040.json',
    'assets/levels/depot/starter-041.json',
    'assets/levels/depot/starter-042.json',
    'assets/levels/depot/starter-043.json',
    'assets/levels/depot/starter-044.json',
    // The turntable block (D-024's grid puts a new cell at 45; D-059 is
    // the cell). 45 to 48 teach the plate alone, then it meets ice, then a
    // procedure whose body the corner plates hand back rotated.
    'assets/levels/depot/starter-045.json',
    'assets/levels/depot/starter-046.json',
    'assets/levels/depot/starter-047.json',
    'assets/levels/depot/starter-048.json',
    'assets/levels/depot/starter-049.json',
    'assets/levels/depot/starter-050.json',
  ];

  /// Every level the *repository* holds, whatever this build ships.
  static const allPaths = <String>[..._starterPaths, ..._depotPaths];

  static List<String> get assetPaths => isDemo ? _starterPaths : allPaths;

  final List<LevelDefinition> levels;

  int get length => levels.length;

  LevelDefinition operator [](int index) => levels[index];

  int indexOfId(String levelId) {
    return levels.indexWhere((level) => level.id == levelId);
  }

  bool containsId(String levelId) => indexOfId(levelId) >= 0;
}
