import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/presentation/board_painter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('paper flattens only after its cell enters the robot trail', () {
    const paper = GridPosition(2, 1);

    expect(
      BoardPainter.paperIsFlattened(const [
        GridPosition(0, 1),
        GridPosition(1, 1),
      ], paper),
      isFalse,
    );
    expect(
      BoardPainter.paperIsFlattened(const [
        GridPosition(0, 1),
        GridPosition(1, 1),
        GridPosition(2, 1),
      ], paper),
      isTrue,
    );
  });
}
