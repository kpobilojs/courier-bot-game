import '../domain/grid_position.dart';
import '../domain/level_definition.dart';

/// The small things that live on the floor and mean nothing.
///
/// There used to be a drawn crack here too, from before the floor sheets
/// carried their own. Two cracks made of different material on the same board
/// is not seasoning, it is a defect: the vector one is a hairline in a flat
/// ink, the raster ones have depth and grain, and side by side the drawn one
/// reads as a rendering fault. The floor owns cracks now; this owns objects
/// lying on it.
enum DecorKind {
  /// A crumpled paper ball.
  paper,

  /// A dropped bolt with its nut alongside.
  bolt,

  /// A spider that scurries aside when the robot comes near.
  critter,
}

/// One piece of ambient decoration, pinned to a cell.
class DecorItem {
  const DecorItem({
    required this.cell,
    required this.kind,
    required this.dx,
    required this.dy,
    required this.variant,
  });

  final GridPosition cell;
  final DecorKind kind;

  /// Offset from the centre of the cell, in fractions of a cell.
  ///
  /// Decoration is pushed into a corner rather than scattered near the middle.
  /// The route is drawn through cell centres, so anything near one ends up
  /// with a line through it — which reads as the litter meaning something,
  /// exactly what this is not allowed to do.
  final double dx;
  final double dy;

  /// Selects between drawn variants of the same kind.
  final int variant;
}

/// Ambient decoration for one level.
///
/// Decoration is chosen once from the level's stable ID, so it never moves
/// between frames, runs or sessions — a floor that reshuffled itself while the
/// player was reading the board would be worse than a bare one.
///
/// It also never carries a rule. Two things guarantee that: a cell that means
/// something is never a candidate, and the painter draws every item beneath the
/// route, the props and the robot.
class BoardDecor {
  const BoardDecor(this.items);

  /// The most a board may carry. It may carry fewer, and usually does.
  ///
  /// Deliberately low either way: this is seasoning, and the board is the thing
  /// being read.
  static const maxItems = 3;

  final List<DecorItem> items;

  factory BoardDecor.forLevel(LevelDefinition level) {
    final candidates = <GridPosition>[];
    for (var y = 0; y < level.height; y++) {
      for (var x = 0; x < level.width; x++) {
        final cell = GridPosition(x, y);
        if (_isFree(level, cell)) {
          candidates.add(cell);
        }
      }
    }
    if (candidates.isEmpty) {
      return const BoardDecor([]);
    }

    final random = _Lcg(_seed(level.id));
    // Fisher-Yates, so every free cell has an equal chance rather than the
    // top-left corner always winning.
    for (var i = candidates.length - 1; i > 0; i--) {
      final j = random.nextInt(i + 1);
      final swap = candidates[i];
      candidates[i] = candidates[j];
      candidates[j] = swap;
    }

    // Dealt, not drawn one at a time. Independent draws from four kinds
    // repeated rarely enough to pass for chance; from three they repeat often,
    // and a board that came up spider, spider, spider reads as an infestation
    // rather than as litter. Shuffling and dealing keeps the variety exact
    // while staying as deterministic as the rest of this.
    final kinds = List<DecorKind>.of(DecorKind.values);
    for (var i = kinds.length - 1; i > 0; i--) {
      final j = random.nextInt(i + 1);
      final swap = kinds[i];
      kinds[i] = kinds[j];
      kinds[j] = swap;
    }
    // One, two or three. Every board carrying exactly three was a pattern of
    // its own -- and the owner's point stands on its own terms: a floor is not
    // tidy about how much is dropped on it.
    var count = 1 + random.nextInt(maxItems);
    if (count > candidates.length) {
      count = candidates.length;
    }
    return BoardDecor([
      for (var i = 0; i < count; i++)
        () {
          final cell = candidates[i];
          final kind = kinds[i % kinds.length];
          // The paper ball is the one piece of litter meant to be run over, so
          // it lies where the robot goes: near the middle, where the route
          // passes. Everything else stays in a corner for the reason that rule
          // was written -- the route is drawn through cell centres, and litter
          // with a line through it reads as litter that means something.
          //
          // Not dead centre: a ball placed exactly on the mark reads as placed.
          final loose = kind == DecorKind.paper;
          return DecorItem(
            cell: cell,
            kind: kind,
            dx: loose
                ? _nearCentre(random)
                : _away(_corner(random), cell.x, level.width),
            dy: loose
                ? _nearCentre(random)
                : _away(_corner(random), cell.y, level.height),
            variant: random.nextInt(3),
          );
        }(),
    ]);
  }

  /// Keep decoration out of the plate's corners, where the frame's screws are.
  ///
  /// Decoration is pushed into a corner of its cell on purpose, and the screws
  /// are set into the corner stones about a tenth of a cell in from the plate.
  /// In a corner cell those two rules aim at the same spot, and a paper scrap
  /// landed on a screw head -- which reads as a mistake because it is one.
  ///
  /// Fixed by choosing the corner rather than by drawing order: a scrap
  /// *under* a screw still looks pinned there. Only the outermost cells are
  /// touched, and only the axis that faces the edge, so every other cell keeps
  /// a free choice of corner.
  static double _away(double offset, int index, int extent) {
    if (index == 0) return offset.abs();
    if (index == extent - 1) return -offset.abs();
    return offset;
  }

  /// A cell may hold decoration only when nothing about it matters to the
  /// puzzle, and when it is not close enough to the dock to crowd it.
  ///
  /// Terrain counts as mattering. A dropped bolt lying on a conveyor reads as
  /// cargo the belt is carrying, which is a rule the game does not have.
  ///
  /// A turntable counts too, and is the easiest one to miss, because it is
  /// drawn as floor rather than as something sitting on the floor. It is the
  /// one cell that changes a facing (D-059), so a spider parked on the disc
  /// reads as the thing that turns the robot.
  static bool _isFree(LevelDefinition level, GridPosition cell) {
    if (level.walls.contains(cell) ||
        level.balloons.contains(cell) ||
        level.ice.contains(cell) ||
        level.conveyors.containsKey(cell) ||
        level.turntables.containsKey(cell) ||
        cell == level.dockPosition ||
        cell == level.parcelPosition ||
        cell == level.robotStart) {
      return false;
    }
    final dock = level.dockPosition;
    final touchesDock = (cell.x - dock.x).abs() + (cell.y - dock.y).abs() <= 1;
    return !touchesDock;
  }

  /// A position in one corner of the cell: far enough out that the route line
  /// and the robot pass clear of it, close enough in that it still reads as
  /// belonging to this square rather than straddling the grid line.
  /// Close enough to the cell's centre that the robot passes over it.
  ///
  /// Uses the same two draws as [_corner], so switching a piece between the two
  /// does not shift everything after it in the sequence.
  static double _nearCentre(_Lcg random) {
    final side = random.nextInt(2) == 0 ? -1 : 1;
    return side * random.nextInt(7) / 100;
  }

  static double _corner(_Lcg random) {
    final side = random.nextInt(2) == 0 ? -1 : 1;
    return side * (26 + random.nextInt(7)) / 100;
  }

  /// A stable 32-bit hash of the level ID. `String.hashCode` is not promised to
  /// be stable across Dart versions, and this has to hold across releases.
  ///
  /// The FNV multiply is done as shifts and adds rather than as `hash * prime`.
  /// On the VM that would be the same number; compiled to JavaScript it is not,
  /// because `int` is a double there and the product of a 31-bit hash and the
  /// 24-bit prime needs 55 bits. The rounding is silent, and the level's floor
  /// comes out different in a browser than on a phone.
  static int _seed(String id) {
    var hash = 0x811C9DC5;
    for (final unit in id.codeUnits) {
      hash ^= unit;
      // 0x01000193 == (1 << 24) + (1 << 8) + 0x93, and every term is masked
      // back to 32 bits before it is added, so nothing ever exceeds 2^32.
      hash =
          (((hash << 24) & _mask32) +
              ((hash << 8) & _mask32) +
              ((hash * 0x93) & _mask32)) &
          _mask32;
    }
    hash &= 0x7FFFFFFF;
    return hash == 0 ? 1 : hash;
  }

  static const _mask32 = 0xFFFFFFFF;
}

/// A tiny xorshift generator, so decoration is reproducible without depending
/// on the platform's random implementation — or on its integers.
///
/// This used to be a linear congruential generator, and it was reproducible
/// everywhere except where it mattered. `state * 1103515245` needs 61 bits for
/// a 31-bit state; on the VM that is exact, but compiled to JavaScript an `int`
/// is a double and everything past 53 bits is rounded away. The same level drew
/// one floor in `flutter test` and on a phone, and a different one in the
/// browser — so the checked-in screenshots described a board no web player ever
/// saw.
///
/// Xorshift uses only shifts and xor. Dart compiles those to JavaScript's own
/// 32-bit bitwise operators, which are exact, so every platform now walks the
/// same sequence.
class _Lcg {
  _Lcg(int state) : _state = state & 0xFFFFFFFF == 0 ? 1 : state & 0xFFFFFFFF;

  int _state;

  int nextInt(int max) {
    var x = _state;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    _state = x;
    return (x >> 8) % max;
  }
}
