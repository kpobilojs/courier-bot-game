import 'dart:ui' as ui;

import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/board_painter.dart';
import 'package:courier_bot/theme/courier_colors.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final _level = LevelDefinition(
  schemaVersion: 2,
  id: 'board-resolution',
  packId: 'test',
  title: 'Board resolution',
  instruction: 'Test.',
  width: 4,
  height: 3,
  robotStart: const GridPosition(0, 1),
  robotDirection: Direction.east,
  parcelPosition: const GridPosition(1, 1),
  dockPosition: const GridPosition(3, 1),
  walls: const {},
  allowedCommands: const {RobotCommand.forward, RobotCommand.action},
  instructionLimit: 5,
  procedureSlots: 0,
  parCommands: 5,
);

Future<ui.Image> _render(Size size) async {
  final recorder = ui.PictureRecorder();
  BoardPainter(
    palette: CourierColors.standard.board,
    frame: BoardFrame(
      level: _level,
      pose: const RobotPose(x: 0, y: 1, angle: 0, carrying: false),
      parcelPosition: const GridPosition(1, 1),
      delivered: false,
      trail: const [],
    ),
  ).paint(Canvas(recorder), size);
  return recorder.endRecording().toImage(size.width.ceil(), size.height.ceil());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('floor joins share the accepted frame ink and scale uniformly', () {
    final palette = CourierColors.standard.board;
    expect(palette.cellSeam, palette.plateEdge);
    expect(palette.cellJoin, palette.plateEdge);
    expect(BoardPainter.floorGapForCell(160), 2);
    expect(BoardPainter.floorGapForCell(42), 1);
    expect(BoardPainter.floorGapForCell(96), closeTo(1.2, 1e-9));
  });

  test('material LOD uses the final physical sprite size', () {
    expect(
      BoardPainter.usesCompactMaterial(logicalSize: 42, devicePixelRatio: 3),
      isTrue,
    );
    expect(
      BoardPainter.usesCompactMaterial(logicalSize: 43, devicePixelRatio: 3),
      isFalse,
    );
    expect(
      BoardPainter.usesCompactMaterial(logicalSize: 92, devicePixelRatio: 1),
      isTrue,
    );
  });

  for (final size in const <(String, Size)>[
    ('phone', Size(180, 140)),
    ('large desktop', Size(800, 620)),
  ]) {
    testWidgets('layered board rim renders at ${size.$1} size', (tester) async {
      await tester.runAsync(() async {
        final image = await _render(size.$2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        expect(bytes, isNotNull);
        expect(bytes!.lengthInBytes, greaterThan(100));
      });
    });
  }
}
