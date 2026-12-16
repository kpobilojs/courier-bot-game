// Renders a cell's exact geometry at sprite size, as a reference for whoever
// draws it. Not part of CI.
//
//   flutter test --update-goldens tool/wall_reference.dart
//
// BoardGeometry.fit insets by a 7 px margin and then takes the SMALLER of
// (width - 14) / columns and (height - 14) / rows, so a canvas sized only for
// the width silently lands on whatever the height allows. The first version of
// this file asked for 2560 x 512 and got cells of 498, which is why
// docs/art/wall-reference.png was cropped off the pitch: its three cells sat at
// different sub-cell offsets and the crop caught the board's own border. A
// difference measured against it was measuring registration.
//
// So size the canvas from the cell: 5 x 512 + 14 by 3 x 512 + 14 makes both
// terms exactly 512, and the board lands at origin (7, 7). Three rows rather
// than one because the plate's ink border runs along the top and bottom of the
// board, which on a single row would cross every cell; the middle row has floor
// above and below it instead.
//
// The three wall cells are then exactly (519, 519) to (2055, 1031) -- 1536 x
// 512, three aligned cells, croppable with no judgement involved:
//
//   python3 -c "from PIL import Image; \
//     Image.open('tool/shots/dev-wall-reference.png').crop((519,519,2055,1031)) \
//       .save('docs/art/wall-reference.png')"
import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/board_painter.dart';
import 'package:courier_bot/theme/courier_colors.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('wall geometry at 512', (tester) async {
    // 5 x 512 + 14 by 3 x 512 + 14: both terms of BoardGeometry.fit's min()
    // come out at exactly 512.
    tester.view.physicalSize = const Size(2574, 1550);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final level = LevelDefinition(
      schemaVersion: 2,
      id: 'wall-reference',
      packId: 'test',
      title: 'Wall reference',
      instruction: 'Reference.',
      width: 5,
      height: 3,
      robotStart: const GridPosition(0, 0),
      robotDirection: Direction.east,
      parcelPosition: const GridPosition(0, 0),
      dockPosition: const GridPosition(4, 2),
      // The middle row, so the crop has floor above and below rather than the
      // plate's ink border.
      walls: {
        const GridPosition(1, 1),
        const GridPosition(2, 1),
        const GridPosition(3, 1),
      },
      allowedCommands: const {RobotCommand.forward, RobotCommand.action},
      instructionLimit: 6,
      procedureSlots: 0,
      parCommands: 6,
    );

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: Builder(
          builder: (context) => CustomPaint(
            size: const Size(2574, 1550),
            painter: BoardPainter(
              palette: CourierColors.of(context).board,
              frame: BoardFrame(
                level: level,
                pose: const RobotPose(x: 0, y: 0, angle: 0, carrying: false),
                parcelPosition: null,
                delivered: false,
                trail: const [GridPosition(0, 0)],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await expectLater(
      find.byType(CustomPaint).first,
      matchesGoldenFile('shots/dev-wall-reference.png'),
    );
  });
}
