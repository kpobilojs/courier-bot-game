import 'dart:io';

import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/board_decor.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:flutter_test/flutter_test.dart';

/// Decoration must not land on the frame's corner screws.
///
/// Both rules are individually right and together they collide. Decoration is
/// pushed into a corner of its cell, because the route is drawn through cell
/// centres and litter near one reads as meaning something. The screws are set
/// into the corner stones about a tenth of a cell in from the plate. In an
/// outermost cell those aim at the same place, and a paper scrap came out
/// sitting on a screw head.
///
/// The painter draws decoration *after* the screws, so nothing hides it. The
/// fix is in the placing, and this is what holds it: in a cell on the board's
/// edge, the offset on the axis facing that edge points inward.
void main() {
  const loader = LevelLoader();

  test('no decoration is pushed toward a board edge', () async {
    for (final path in LevelCatalog.allPaths) {
      final level = loader.decode(
        await File(path).readAsString(),
        sourceName: path,
      );
      _check(level);
      // The board may be presented turned, and the decor is rebuilt from the
      // turned level, so that arrangement has to hold too.
      _check(level.turnedClockwise());
    }
  });
}

void _check(LevelDefinition level) {
  for (final item in BoardDecor.forLevel(level).items) {
    // Paper sits near the cell's centre, on the route, so it is nowhere near a
    // screw whatever cell it is in. The lean rule is for the pieces that are
    // pushed into a corner.
    if (item.kind == DecorKind.paper) {
      expect(item.dx.abs(), lessThan(0.07));
      expect(item.dy.abs(), lessThan(0.07));
      continue;
    }
    if (item.cell.x == 0) {
      expect(
        item.dx,
        greaterThanOrEqualTo(0),
        reason:
            '${level.id} ${item.kind.name} at ${item.cell} '
            'leans off the left edge, into the screw',
      );
    }
    if (item.cell.x == level.width - 1) {
      expect(
        item.dx,
        lessThanOrEqualTo(0),
        reason:
            '${level.id} ${item.kind.name} at ${item.cell} '
            'leans off the right edge, into the screw',
      );
    }
    if (item.cell.y == 0) {
      expect(item.dy, greaterThanOrEqualTo(0), reason: '${level.id} top edge');
    }
    if (item.cell.y == level.height - 1) {
      expect(item.dy, lessThanOrEqualTo(0), reason: '${level.id} bottom edge');
    }
  }
}
