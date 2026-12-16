import 'package:courier_bot/game/presentation/board_painter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a cell always draws a tile of its own tone', () {
    // The checker is load-bearing: counting cells is the core planning act, so
    // the shuffle across six sprites must not break the alternation. Even cells
    // take even indices, odd cells odd ones, and the sheet is ordered
    // light, dark, light, dark, light, dark.
    for (var y = 0; y < 12; y++) {
      for (var x = 0; x < 12; x++) {
        final variant = BoardPainter.floorVariant(x, y);
        expect(variant, inInclusiveRange(0, 5));
        expect(
          variant.isEven,
          (x + y).isEven,
          reason: 'cell ($x,$y) drew the wrong tone',
        );
      }
    }
  });

  test('neighbouring cells of a tone do not all draw the same tile', () {
    // Six sprites are pointless if the hash collapses. Three of each tone
    // exist, and a 12x12 board should reach all of them.
    final seen = <int>{
      for (var y = 0; y < 12; y++)
        for (var x = 0; x < 12; x++) BoardPainter.floorVariant(x, y),
    };
    expect(seen, hasLength(6));
  });

  test('the choice is stable, so every platform lays the same floor', () {
    // Pinned rather than recomputed: dart2js integers are doubles, and an
    // unmasked hash drifts between web and mobile. A level once had two
    // different floors depending on the platform.
    expect(
      [for (var x = 0; x < 8; x++) BoardPainter.floorVariant(x, 0)],
      [2, 3, 0, 5, 0, 5, 4, 1],
    );
  });
}
