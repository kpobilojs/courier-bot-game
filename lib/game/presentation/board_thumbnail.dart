import 'package:flutter/widgets.dart';

import '../../theme/courier_colors.dart';
import '../domain/level_definition.dart';
import 'board_decor.dart';
import 'board_painter.dart';

/// A small, static picture of a level in its starting position.
///
/// Reuses the play-board painter so the level list and the level itself can
/// never drift apart visually.
class BoardThumbnail extends StatelessWidget {
  const BoardThumbnail({required this.level, this.size = 56, super.key});

  final LevelDefinition level;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = CourierColors.of(context).board;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: BoardPainter(
          palette: palette,
          frame: BoardFrame(
            level: level,
            // The list shows the puzzle, not the housekeeping: at thumbnail
            // size the ambient detail would only be noise.
            decor: const BoardDecor([]),
            pose: RobotPose(
              x: level.robotStart.x.toDouble(),
              y: level.robotStart.y.toDouble(),
              angle: angleFor(level.robotDirection),
              carrying: false,
            ),
            parcelPosition: level.parcelPosition,
            delivered: false,
            trail: const [],
          ),
        ),
      ),
    );
  }
}
