import 'grid_position.dart';

enum Direction {
  north,
  east,
  south,
  west;

  static Direction parse(String value) {
    return Direction.values.firstWhere(
      (direction) => direction.name == value,
      orElse: () => throw FormatException('Unknown direction: $value'),
    );
  }

  Direction turnLeft() => Direction.values[(index + 3) % 4];

  Direction turnRight() => Direction.values[(index + 1) % 4];

  GridPosition get delta => switch (this) {
    Direction.north => const GridPosition(0, -1),
    Direction.east => const GridPosition(1, 0),
    Direction.south => const GridPosition(0, 1),
    Direction.west => const GridPosition(-1, 0),
  };
}

/// Which way a turntable turns what drives onto it.
///
/// A quarter turn, and only ever a quarter: a half turn is two of these and a
/// player can see that on the board, whereas a cell that could turn any amount
/// would need a number drawn on it.
enum TurnSense {
  left,
  right;

  static TurnSense parse(String value) {
    return TurnSense.values.firstWhere(
      (sense) => sense.name == value,
      orElse: () => throw FormatException('Unknown turn: $value'),
    );
  }

  Direction applyTo(Direction facing) =>
      this == TurnSense.left ? facing.turnLeft() : facing.turnRight();

  /// The same turntable seen on a board turned a quarter clockwise.
  ///
  /// Unchanged, and that is the point: the cell turns *relative* to whatever
  /// arrives, so rotating the board rotates the arrival and the exit together.
  TurnSense get turnedClockwise => this;
}
