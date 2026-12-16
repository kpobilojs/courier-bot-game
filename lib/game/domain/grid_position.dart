class GridPosition {
  const GridPosition(this.x, this.y);

  final int x;
  final int y;

  GridPosition operator +(GridPosition other) {
    return GridPosition(x + other.x, y + other.y);
  }

  @override
  bool operator ==(Object other) {
    return other is GridPosition && other.x == x && other.y == y;
  }

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => '($x, $y)';
}
