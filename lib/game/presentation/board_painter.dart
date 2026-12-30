import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'board_sprites.dart';
import '../domain/direction.dart';
import '../domain/grid_position.dart';
import '../domain/level_definition.dart';
import 'board_decor.dart';

enum _FrameCorner { topLeft, topRight, bottomLeft }

/// Colours used by [BoardPainter].
///
/// The painter never reads global theme state, so board rendering can be
/// exercised in tests and previewed without a [BuildContext].
///
/// Every solid object carries three of these: a lit top face, a shaded front
/// face and the ink line around both. That trio is the whole style.
class BoardPalette {
  const BoardPalette({
    required this.plate,
    required this.plateEdge,
    required this.plateAccent,
    required this.plateHighlight,
    required this.cell,
    required this.cellAlt,
    required this.cellSeam,
    required this.cellJoin,
    required this.gridLine,
    required this.wallTop,
    required this.wallFront,
    required this.wallEdge,
    required this.wallMortar,
    required this.robotTop,
    required this.robotFront,
    required this.robotEdge,
    required this.robotTread,
    required this.robotBumper,
    required this.robotEye,
    required this.parcel,
    required this.parcelEdge,
    required this.parcelTape,
    required this.dockFill,
    required this.dockEdge,
    required this.dockMark,
    required this.trail,
    required this.blocked,
    required this.success,
    required this.shadow,
    required this.litterPaper,
    required this.litterMetal,
    required this.litterBrass,
    required this.critter,
    required this.iceFill,
    required this.iceEdge,
    required this.iceSheen,
    required this.beltFill,
    required this.beltSlat,
    required this.beltEdge,
    required this.beltArrow,
    required this.balloon,
    required this.balloonShade,
    required this.balloonSheen,
  });

  final Color plate;
  final Color plateEdge;
  final Color plateAccent;
  final Color plateHighlight;
  final Color cell;
  final Color cellAlt;

  /// The gap between laid tiles. The accepted 2026-09-03 floor study makes it
  /// the same warm ink as the outer frame, so the grid and frame are one
  /// material rather than two unrelated outlines.
  final Color cellSeam;

  /// Compatibility token for the tile join. It equals [plateEdge] in the
  /// accepted palette; keep the name because alternate palettes may still
  /// distinguish their seam material.
  final Color cellJoin;
  final Color gridLine;
  final Color wallTop;
  final Color wallFront;
  final Color wallEdge;
  final Color wallMortar;
  final Color robotTop;
  final Color robotFront;
  final Color robotEdge;
  final Color robotTread;
  final Color robotBumper;
  final Color robotEye;
  final Color parcel;
  final Color parcelEdge;
  final Color parcelTape;
  final Color dockFill;
  final Color dockEdge;
  final Color dockMark;
  final Color trail;
  final Color blocked;
  final Color success;
  final Color shadow;

  final Color litterPaper;
  final Color litterMetal;
  final Color litterBrass;
  final Color critter;
  final Color iceFill;
  final Color iceEdge;
  final Color iceSheen;
  final Color beltFill;
  final Color beltSlat;
  final Color beltEdge;
  final Color beltArrow;
  final Color balloon;
  final Color balloonShade;
  final Color balloonSheen;
}

/// Continuous, interpolated pose of the robot for one painted frame.
class RobotPose {
  const RobotPose({
    required this.x,
    required this.y,
    required this.angle,
    required this.carrying,
  });

  /// Fractional board coordinates: `(0, 0)` is the top-left cell.
  final double x;
  final double y;

  /// Facing angle in radians, where `0` points north.
  final double angle;
  final bool carrying;

  /// The same pose on a board turned a quarter clockwise, where [rows] is the
  /// height of the board *before* the turn.
  ///
  /// The position uses the board's own continuous coordinates, so the turn is
  /// the cell map applied to fractional values -- a robot halfway between two
  /// cells stays halfway between the same two.
  RobotPose turnedClockwise(int rows) => RobotPose(
    x: rows - 1 - y,
    y: x,
    angle: angle + math.pi / 2,
    carrying: carrying,
  );

  /// Unit vector the robot is facing, in board coordinates.
  Offset get facing => Offset(math.sin(angle), -math.cos(angle));
}

/// Everything the board needs to draw one frame.
/// A run that ended against something solid.
///
/// Both causes are one event: a wall in the next cell, or no next cell at all
/// because the board stops there. The player did the same thing and the robot
/// did the same thing, so the board says so the same way — [face] is the line
/// it hit, computed from the two cells rather than from which of the two
/// causes it was.
class BoardCrash {
  const BoardCrash({required this.into, required this.from});

  /// The cell the robot could not enter. May be off the board.
  final GridPosition into;

  /// The cell it was standing in when it tried. Always on the board.
  final GridPosition from;

  BoardCrash turnedClockwise(int rows) {
    GridPosition turn(GridPosition p) => GridPosition(rows - 1 - p.y, p.x);
    return BoardCrash(into: turn(into), from: turn(from));
  }

  @override
  bool operator ==(Object other) =>
      other is BoardCrash && other.into == into && other.from == from;

  @override
  int get hashCode => Object.hash(into, from);

  @override
  String toString() => 'BoardCrash($from -> $into)';
}

class BoardFrame {
  const BoardFrame({
    required this.level,
    required this.pose,
    required this.parcelPosition,
    required this.delivered,
    required this.trail,
    this.popped = const {},
    this.decor = const BoardDecor([]),
    this.burstingBalloon,
    this.crash,
    this.spinningPlate,
    this.plateSpin = 0,
    this.turntableQuarterTurns = const {},
    this.motion = 1,
    this.moving = false,
    this.turning = false,
    this.turnDirection = 0,
    this.collisionAnimating = false,
    this.bump = 0,
    this.pickup = 0,
    this.delivery = 0,
    this.deliveredExit = 0,
    this.burst = 0,
  });

  final LevelDefinition level;
  final RobotPose pose;

  /// Parcel still sitting on the board, or `null` once it is carried/delivered.
  final GridPosition? parcelPosition;
  final bool delivered;

  /// Cells the robot has already visited during this playback, oldest first.
  final List<GridPosition> trail;

  /// Balloons already burst in this playback. They are not drawn.
  final Set<GridPosition> popped;

  /// Balloon removed by the current transition, retained just long enough to
  /// paint its burst rather than making it disappear between two frames.
  final GridPosition? burstingBalloon;

  /// Ambient floor decoration. Never affects play.
  final BoardDecor decor;

  /// Where the run ended against something, or null if it did not.
  final BoardCrash? crash;

  /// The plate turning the robot, and how far through that beat it is.
  ///
  /// The disc does not sweep round. It is one drawing, turned by a whole
  /// quarter once, halfway through the robot's turn, while the robot covers it
  /// ([turntableQuarterFor]).
  final GridPosition? spinningPlate;
  final double plateSpin;

  /// Completed quarter turns of every circular insert in authored coordinates.
  /// Zero is the selected source orientation; left subtracts and right adds.
  ///
  /// Counted clockwise on screen, whatever the plate's sense, and kept in
  /// 0..3: a left plate's first turn is 3, which is one quarter anticlockwise
  /// -- the way the robot on it turned. The painter turns the disc by exactly
  /// this many clockwise quarters, and a board turned for display adds one.
  final Map<GridPosition, int> turntableQuarterTurns;

  /// Which quarter the disc is showing now.
  ///
  /// It swaps rather than sweeps, and the swap is hidden: the robot has come to
  /// rest on the plate and is covering the disc, so the mark simply *is* the
  /// new one when it next becomes visible. A continuous sweep was built first
  /// and is not what the owner wants -- and it would also drag the drawing's
  /// own light round with it, which a swap under cover never shows.
  ///
  /// [turntableQuarterTurns] already holds the just-completed simulation step
  /// while its animation still plays, so a plate mid-turn is one quarter ahead
  /// of what the player should see until the swap.
  int turntableQuarterFor(GridPosition cell, TurnSense sense) {
    var quarter = turntableQuarterTurns[cell] ?? 0;
    if (spinningPlate == cell && plateSpin < _discSwap) {
      quarter -= sense == TurnSense.left ? -1 : 1;
    }
    return _normaliseQuarter(quarter);
  }

  /// How far into the robot's own turn the disc changes.
  ///
  /// Half: the robot is squarely over the plate and has begun turning, so the
  /// swap is both covered and motivated.
  static const _discSwap = 0.5;

  static int _normaliseQuarter(int value) => ((value % 4) + 4) % 4;

  /// 0..1 progress of the current presentation transition. [moving] and
  /// [turning] identify how the robot and nearby floor should use that beat.
  final double motion;
  final bool moving;
  final bool turning;

  /// Signed quarter-turn direction while [turning]: negative is left and
  /// positive is right. It only drives the two tread belts in opposite
  /// directions; the interpolated [pose] remains the source of orientation.
  final double turnDirection;

  /// Whether [bump] is still traversing the impact beat. Once it finishes, a
  /// blocked robot keeps its lightly damaged raster but the flying debris is
  /// gone.
  final bool collisionAnimating;

  /// 0..1 progress of the collision nudge, pickup pop and delivery pulse.
  final double bump;
  final double pickup;
  final double delivery;

  /// 0..1 of the delivered crate being taken off the dock.
  ///
  /// A delivered parcel used to sit on the dock for the rest of the level,
  /// under a robot parked on the same square, beside the dock's own border and
  /// the tick that confirms the delivery. Four things on the one cell the
  /// player was aiming at, and only one of them still had anything to say.
  ///
  /// So it leaves, and the owner's reading of why is the one drawn: something
  /// collects it. The tick stays, so the cell still reports the outcome.
  final double deliveredExit;
  final double burst;

  /// The same frame, turned a quarter clockwise for display.
  ///
  /// Presentation only. The session keeps running on the level as authored and
  /// never learns about this, which is what lets the orientation follow the
  /// window without touching game state -- and it is safe because the board
  /// takes no input, so there is no inverse transform to get wrong.
  ///
  /// [decor] is not turned here. It is derived from the level, so the caller
  /// rebuilds it from the turned level instead; the pebbles land in different
  /// places, which is seasoning and not information.
  BoardFrame turnedClockwise() {
    final rows = level.height;
    GridPosition turn(GridPosition p) => GridPosition(rows - 1 - p.y, p.x);
    return BoardFrame(
      level: level.turnedClockwise(),
      pose: pose.turnedClockwise(rows),
      parcelPosition: parcelPosition == null ? null : turn(parcelPosition!),
      delivered: delivered,
      trail: [for (final cell in trail) turn(cell)],
      popped: {for (final cell in popped) turn(cell)},
      decor: decor,
      burstingBalloon: burstingBalloon == null ? null : turn(burstingBalloon!),
      crash: crash?.turnedClockwise(rows),
      spinningPlate: spinningPlate == null ? null : turn(spinningPlate!),
      plateSpin: plateSpin,
      turntableQuarterTurns: {
        for (final cell in level.turntables.keys)
          turn(cell): _normaliseQuarter((turntableQuarterTurns[cell] ?? 0) + 1),
      },
      motion: motion,
      moving: moving,
      turning: turning,
      turnDirection: turnDirection,
      collisionAnimating: collisionAnimating,
      bump: bump,
      pickup: pickup,
      delivery: delivery,
      deliveredExit: deliveredExit,
      burst: burst,
    );
  }
}

/// Board layout maths, shared by the painter and by hit testing.
class BoardGeometry {
  BoardGeometry._({
    required this.cell,
    required this.origin,
    required this.plate,
  });

  factory BoardGeometry.fit(Size size, LevelDefinition level) {
    // Keep enough room for the outline and its lower shadow at both ends of
    // the supported size range. Unlike the old fixed 7 dp inset, this stays in
    // proportion on a small phone and on a capped desktop board.
    final nominalCell = math.min(
      size.width / level.width,
      size.height / level.height,
    );
    final margin = (nominalCell * 0.1).clamp(4.0, 11.0).toDouble();
    final available = Size(
      math.max(1.0, size.width - margin * 2),
      math.max(1.0, size.height - margin * 2),
    );
    final cell = math.max(
      1.0,
      math.min(available.width / level.width, available.height / level.height),
    );
    final boardWidth = cell * level.width;
    final boardHeight = cell * level.height;
    final origin = Offset(
      (size.width - boardWidth) / 2,
      (size.height - boardHeight) / 2,
    );
    return BoardGeometry._(
      cell: cell,
      origin: origin,
      plate: Rect.fromLTWH(origin.dx, origin.dy, boardWidth, boardHeight),
    );
  }

  final double cell;
  final Offset origin;
  final Rect plate;

  Rect cellRect(num x, num y) {
    return Rect.fromLTWH(
      origin.dx + x * cell,
      origin.dy + y * cell,
      cell,
      cell,
    );
  }

  Offset center(num x, num y) => cellRect(x, y).center;
}

/// Draws the puzzle board.
///
/// Rendering is a pure function of [frame]: it reads no mutable game state and
/// can never change a simulation result.
class BoardPainter extends CustomPainter {
  const BoardPainter({
    required this.frame,
    required this.palette,
    this.sprites = BoardSprites.empty,
    this.devicePixelRatio = 1,
  });

  final BoardFrame frame;

  /// The raster art, when it has been drawn. Empty until then, and every cell
  /// falls back to being painted.
  final BoardSprites sprites;
  final BoardPalette palette;
  final double devicePixelRatio;

  static const _paperWhite = Color(0xFFFFFBF2);
  static const _warmInk = Color(0xFF33241A);

  static Color _lit(Color color, [double amount = 0.18]) {
    return Color.lerp(color, _paperWhite, amount)!;
  }

  static Color _shaded(Color color, [double amount = 0.14]) {
    return Color.lerp(color, _warmInk, amount)!;
  }

  /// Three quiet colour stops are enough to suggest painted volume without
  /// turning a small phone board into glossy 3D. The same helper is used at
  /// every scale, so thumbnails and seven-cell boards keep the same lighting.
  static Paint _paintedFill(
    Rect bounds,
    Color color, {
    double light = 0.2,
    double shade = 0.13,
  }) {
    return Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_lit(color, light), color, _shaded(color, shade)],
        stops: const [0, 0.52, 1],
      ).createShader(bounds);
  }

  /// Draws one accepted generated material while keeping layout, rotation and
  /// animation in the painter. Small rendered objects use an independently
  /// authored compact atlas: merely shrinking the detailed art makes its dark
  /// contour and smallest facets average away.
  bool _paintMaterialSprite(
    Canvas canvas,
    BoardMaterialSprite material,
    Rect destination, {
    bool contain = true,
    bool castsShadow = true,
  }) {
    final physicalSize = destination.shortestSide * devicePixelRatio;
    final mip = sprites.materialMip(material, physicalSize: physicalSize);
    final wantsCompact = usesCompactMaterial(
      logicalSize: destination.shortestSide,
      devicePixelRatio: devicePixelRatio,
    );
    final preferred = mip ?? sprites.material(material, compact: wantsCompact);
    final sprite =
        preferred ?? sprites.material(material, compact: !wantsCompact);
    if (sprite == null) return false;
    final usesMip = mip != null;
    final usesCompact =
        !usesMip && (preferred != null ? wantsCompact : !wantsCompact);
    var target = destination;
    if (contain) {
      final scale = math.min(
        destination.width / sprite.source.width,
        destination.height / sprite.source.height,
      );
      target = Rect.fromCenter(
        center: destination.center,
        width: sprite.source.width * scale,
        height: sprite.source.height * scale,
      );
    }
    if (castsShadow &&
        (usesMip || usesCompact) &&
        _compactMaterialCastsShadow(material)) {
      canvas.drawOval(
        Rect.fromCenter(
          center: target.center + Offset(0, target.height * 0.31),
          width: target.width * 0.72,
          height: target.height * 0.14,
        ),
        Paint()..color = palette.shadow,
      );
    }
    canvas.drawImageRect(
      sprite.image,
      sprite.source,
      target,
      Paint()
        ..filterQuality = usesMip ? FilterQuality.medium : FilterQuality.high,
    );
    return true;
  }

  static bool _compactMaterialCastsShadow(BoardMaterialSprite material) {
    return const <BoardMaterialSprite>{
      BoardMaterialSprite.wall,
      BoardMaterialSprite.parcel,
      BoardMaterialSprite.paper,
      BoardMaterialSprite.steel,
    }.contains(material);
  }

  /// Compact art is selected from the object's final screen footprint rather
  /// than from the board width. A bolt can need compact lines on a large board
  /// even while a full-cell ice tile is still large enough for detailed art.
  @visibleForTesting
  static bool usesCompactMaterial({
    required double logicalSize,
    required double devicePixelRatio,
  }) => logicalSize * devicePixelRatio <= 128;

  @override
  void paint(Canvas canvas, Size size) {
    final level = frame.level;
    final g = BoardGeometry.fit(size, level);
    final radius = Radius.circular(math.min(g.cell * 0.056, 14));
    final plate = RRect.fromRectAndRadius(g.plate, radius);
    final ink = math.max(2.0, g.cell * 0.042);

    canvas
      ..save()
      ..drawRRect(
        plate.shift(Offset(g.cell * 0.012, g.cell * 0.075)),
        Paint()..color = palette.shadow,
      )
      // A shifted grey outline peeks out only on the lower and right sides.
      // Drawing the plate over it keeps the other two sides quiet and avoids
      // the sweeping corner artefact of the freehand attempt.
      //
      // It used to be a cool blue-teal at 80%, which was the only cold colour
      // anywhere near the board and read as a light source that is not in this
      // scene. A shadow is grey.
      ..drawRRect(
        plate.shift(Offset(g.cell * 0.012, g.cell * 0.052)),
        Paint()
          ..color = palette.plateAccent.withValues(alpha: 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, g.cell * 0.065),
      )
      ..drawRRect(plate, _paintedFill(g.plate, palette.plate, light: 0.12))
      ..save()
      ..clipRRect(plate);

    _paintFloor(canvas, g, level);
    // The screw heads are fixed into the corner stones. Paint them after the
    // floor but before movable game pieces, so they sit on the tiles without
    // ever appearing on top of the robot or a parcel.
    _paintPlateScrews(canvas, g, plate);
    _paintTerrain(canvas, g, level, ink);
    _paintDecor(canvas, g);
    _paintDock(canvas, g, level.dockPosition, ink);
    _paintTrail(canvas, g);
    for (final wall in level.walls) {
      _paintWall(canvas, g, wall, ink);
    }
    for (final balloon in level.balloons) {
      if (!frame.popped.contains(balloon)) {
        _paintBalloon(canvas, g, balloon, ink);
      } else if (frame.burstingBalloon == balloon && frame.burst < 1) {
        _paintBalloonBurst(canvas, g, balloon, ink, frame.burst);
      }
    }
    final parcel = frame.parcelPosition;
    Offset? looseParcelCenter;
    var looseParcelCell = 0.0;
    var looseParcelScale = 1.0;
    var pickup = 0.0;
    if (parcel != null) {
      // How much the robot currently covers the parcel's cell, 0 to 1. A
      // continuous value rather than a threshold keeps the crate from hopping
      // aside in one frame as the robot slides in.
      final overlap =
          (1 -
                  math.max(
                        (frame.pose.x - parcel.x).abs(),
                        (frame.pose.y - parcel.y).abs(),
                      ) /
                      0.5)
              .clamp(0.0, 1.0);
      final resting =
          g.center(parcel.x, parcel.y) +
          _peekOffset(g, level, parcel) * overlap;
      // While it is being collected the crate rises in a short hand-drawn arc
      // and settles into the trolley load. Its end scale matches the carried
      // crate, so the hand-off is continuous rather than a shrink-and-pop.
      final robot = g.center(frame.pose.x, frame.pose.y);
      pickup = Curves.easeInOutCubic.transform(frame.pickup.clamp(0.0, 1.0));
      final load = robot + carriedParcelWorldOffset(g.cell, frame.pose.angle);
      final lift = Offset(0, -math.sin(pickup * math.pi) * g.cell * 0.18);
      looseParcelCenter = Offset.lerp(resting, load, pickup)! + lift;
      looseParcelCell = g.cell * (1 - 0.15 * overlap);
      looseParcelScale = 1 - pickup * 0.32;
    }
    // A parcel resting on the floor belongs behind the robot. When collection
    // starts, it moves above the chassis for the whole lifting arc. The swap
    // happens while the two are still spatially separate, so there is no
    // visible layer pop and no frame where the crate disappears under the body.
    if (looseParcelCenter != null && pickup <= 0) {
      _paintParcel(
        canvas,
        looseParcelCenter,
        looseParcelCell,
        ink,
        scale: looseParcelScale,
      );
    }
    _paintRobot(canvas, g, ink);
    if (looseParcelCenter != null && pickup > 0) {
      _paintParcel(
        canvas,
        looseParcelCenter,
        looseParcelCell,
        ink,
        scale: looseParcelScale,
      );
    }
    if (frame.delivered) {
      _paintDeliveredBadge(canvas, g, level.dockPosition, ink);
    }
    final crash = frame.crash;
    if (crash != null) {
      _paintCollisionEffect(canvas, g, crash, ink);
    }

    canvas.restore();
    _paintPlateFrame(canvas, g, plate);
    canvas.restore();
  }

  /// The accepted frame: dark ink, restrained warm bevel, elongated worn
  /// highlights and chips, and three corner catches. Every mark is fixed in
  /// board-relative coordinates, so a board never flickers between frames.
  void _paintPlateFrame(Canvas canvas, BoardGeometry g, RRect plate) {
    final rect = plate.outerRect;
    final unit = g.cell / 160;
    final frameWidth = math.max(2.0, g.cell * 0.05);
    final edgeTop = rect.top - unit * 2;
    final edgeLeft = rect.left - unit * 2;
    final edgeRight = rect.right + unit * 2;
    final edgeBottom = rect.bottom + unit * 2;

    canvas
      ..drawRRect(
        plate,
        Paint()
          ..color = palette.plateEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = frameWidth,
      )
      ..drawRRect(
        plate.deflate(frameWidth * 0.4),
        Paint()
          ..color = _shaded(palette.plate, 0.24).withValues(alpha: 0.82)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.55, unit * 0.8),
      )
      ..drawRRect(
        plate.deflate(frameWidth * 0.62),
        Paint()
          ..color = _shaded(palette.plate, 0.12).withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.45, unit * 0.75),
      );

    // Long, thin catches and scars run with the frame rather than across it.
    // Segment lengths deliberately differ; repeating one dash reads as UI.
    final warmCatch = Paint()
      ..color = const Color(0xFFECC873).withValues(alpha: 0.78)
      ..strokeWidth = math.max(0.55, unit * 0.85)
      ..strokeCap = StrokeCap.round;
    final paleCatch = Paint()
      ..color = const Color(0xFFF1CE7E).withValues(alpha: 0.42)
      ..strokeWidth = math.max(0.5, unit * 0.75)
      ..strokeCap = StrokeCap.round;
    final darkChip = Paint()
      ..color = const Color(0xFF2A211C).withValues(alpha: 0.8)
      ..strokeWidth = math.max(0.5, unit * 0.9)
      ..strokeCap = StrokeCap.round;
    final ochreChip = Paint()
      ..color = const Color(0xFF62472B).withValues(alpha: 0.7)
      ..strokeWidth = math.max(0.45, unit * 0.8)
      ..strokeCap = StrokeCap.round;

    Offset top(double fraction, [double wobble = 0]) =>
        Offset(rect.left + rect.width * fraction, edgeTop + wobble * unit);
    Offset bottom(double fraction, [double wobble = 0]) =>
        Offset(rect.left + rect.width * fraction, edgeBottom + wobble * unit);
    Offset left(double fraction, [double wobble = 0]) =>
        Offset(edgeLeft + wobble * unit, rect.top + rect.height * fraction);
    Offset right(double fraction, [double wobble = 0]) =>
        Offset(edgeRight + wobble * unit, rect.top + rect.height * fraction);

    canvas
      ..drawLine(top(0.045), top(0.31, -0.15), paleCatch)
      ..drawLine(top(0.39, -0.1), top(0.67, 0.08), warmCatch)
      ..drawLine(top(0.73), top(0.95, 0.15), paleCatch)
      ..drawLine(left(0.055), left(0.31, -0.12), paleCatch)
      ..drawLine(left(0.42), left(0.7, 0.1), warmCatch)
      ..drawLine(top(0.14, 0.1), top(0.245, -0.12), darkChip)
      ..drawLine(top(0.49, -0.08), top(0.61, 0.12), ochreChip)
      ..drawLine(top(0.79, 0.12), top(0.87, -0.1), darkChip)
      ..drawLine(right(0.18, 0.08), right(0.27, -0.12), darkChip)
      ..drawLine(right(0.55, -0.1), right(0.67, 0.12), ochreChip)
      ..drawLine(bottom(0.74, -0.08), bottom(0.84, 0.1), darkChip)
      ..drawLine(bottom(0.34, 0.1), bottom(0.46, -0.1), ochreChip)
      ..drawLine(left(0.71, -0.12), left(0.83, 0.08), darkChip);

    _paintFrameCornerCatch(
      canvas,
      center: Offset(rect.left + plate.tlRadiusX, rect.top + plate.tlRadiusY),
      radius: plate.tlRadiusX + unit * 2,
      startAngle: math.pi,
      horizontalEnd: rect.left + rect.width * 0.11,
      verticalEnd: rect.top + rect.height * 0.11,
      opacity: 0.94,
      corner: _FrameCorner.topLeft,
      unit: unit,
    );
    _paintFrameCornerCatch(
      canvas,
      center: Offset(rect.right - plate.trRadiusX, rect.top + plate.trRadiusY),
      radius: plate.trRadiusX + unit * 2,
      startAngle: -math.pi / 2,
      horizontalEnd: rect.right - rect.width * 0.11,
      verticalEnd: rect.top + rect.height * 0.11,
      opacity: 0.56,
      corner: _FrameCorner.topRight,
      unit: unit,
    );
    _paintFrameCornerCatch(
      canvas,
      center: Offset(
        rect.left + plate.blRadiusX,
        rect.bottom - plate.blRadiusY,
      ),
      radius: plate.blRadiusX + unit * 2,
      startAngle: math.pi / 2,
      horizontalEnd: rect.left + rect.width * 0.11,
      verticalEnd: rect.bottom - rect.height * 0.11,
      opacity: 0.56,
      corner: _FrameCorner.bottomLeft,
      unit: unit,
    );
  }

  void _paintFrameCornerCatch(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required double startAngle,
    required double horizontalEnd,
    required double verticalEnd,
    required double opacity,
    required _FrameCorner corner,
    required double unit,
  }) {
    final colour = const Color(0xFFFFFDF0);
    final width = math.max(0.55, unit * 1.05);
    final arcPaint = Paint()
      ..color = colour.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      math.pi / 2,
      false,
      arcPaint,
    );

    final top = corner != _FrameCorner.bottomLeft;
    final leftSide = corner != _FrameCorner.topRight;
    final tangentX = center.dx;
    final tangentY = top ? center.dy - radius : center.dy + radius;
    final horizontalRect = Rect.fromLTRB(
      math.min(tangentX, horizontalEnd),
      tangentY - width,
      math.max(tangentX, horizontalEnd),
      tangentY + width,
    );
    final horizontalPaint = Paint()
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: leftSide ? Alignment.centerLeft : Alignment.centerRight,
        end: leftSide ? Alignment.centerRight : Alignment.centerLeft,
        colors: [
          colour.withValues(alpha: opacity),
          colour.withValues(alpha: 0),
        ],
      ).createShader(horizontalRect);
    canvas.drawLine(
      Offset(tangentX, tangentY),
      Offset(horizontalEnd, tangentY),
      horizontalPaint,
    );

    final verticalX = leftSide ? center.dx - radius : center.dx + radius;
    final verticalRect = Rect.fromLTRB(
      verticalX - width,
      math.min(center.dy, verticalEnd),
      verticalX + width,
      math.max(center.dy, verticalEnd),
    );
    final verticalPaint = Paint()
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: top ? Alignment.topCenter : Alignment.bottomCenter,
        end: top ? Alignment.bottomCenter : Alignment.topCenter,
        colors: [
          colour.withValues(alpha: opacity),
          colour.withValues(alpha: 0),
        ],
      ).createShader(verticalRect);
    canvas.drawLine(
      Offset(verticalX, center.dy),
      Offset(verticalX, verticalEnd),
      verticalPaint,
    );
  }

  void _paintPlateScrews(Canvas canvas, BoardGeometry g, RRect plate) {
    final inset = g.cell * 0.095;
    final head = math.max(1.6, g.cell * 0.036);
    final screws = <(Offset, double)>[
      (plate.outerRect.topLeft + Offset(inset, inset), 28),
      (plate.outerRect.topRight + Offset(-inset, inset), -17),
      (plate.outerRect.bottomLeft + Offset(inset, -inset), 63),
      (plate.outerRect.bottomRight + Offset(-inset, -inset), -54),
    ];
    for (final screw in screws) {
      final corner = screw.$1;
      final angle = screw.$2 * math.pi / 180;
      canvas
        ..drawCircle(
          corner + Offset(0, head * 0.24),
          head * 1.08,
          Paint()..color = palette.plateEdge.withValues(alpha: 0.48),
        )
        ..drawCircle(
          corner,
          head,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.35, -0.45),
              colors: [palette.plateHighlight, _shaded(palette.plate, 0.36)],
            ).createShader(Rect.fromCircle(center: corner, radius: head)),
        )
        ..drawCircle(
          corner,
          head,
          Paint()
            ..color = palette.plateEdge.withValues(alpha: 0.86)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(0.7, g.cell * 0.012),
        )
        ..save()
        ..translate(corner.dx, corner.dy)
        ..rotate(angle)
        ..drawLine(
          Offset(-head * 0.5, 0),
          Offset(head * 0.5, 0),
          Paint()
            ..color = palette.plateEdge.withValues(alpha: 0.78)
            ..strokeWidth = math.max(0.65, g.cell * 0.01)
            ..strokeCap = StrokeCap.round,
        )
        ..drawLine(
          Offset(-head * 0.42, -head * 0.12),
          Offset(head * 0.42, -head * 0.12),
          Paint()
            ..color = palette.plateHighlight.withValues(alpha: 0.66)
            ..strokeWidth = math.max(0.35, g.cell * 0.0045)
            ..strokeCap = StrokeCap.round,
        )
        ..restore();
    }
  }

  /// Ice, conveyors and turntables. They are floor, not objects: they are
  /// painted inside the cell with no contact shadow, so nothing on the board
  /// looks like it is standing on top of them.
  ///
  /// Each carries its meaning in shape as well as colour — ice by its cracked
  /// sheen, a belt by arrows that point where it carries — because a player
  /// who cannot separate pale blue from warm tan still has to be able to plan.
  void _paintTerrain(
    Canvas canvas,
    BoardGeometry g,
    LevelDefinition level,
    double ink,
  ) {
    for (final cell in level.ice) {
      _paintIce(canvas, g.cellRect(cell.x, cell.y), ink);
    }
    level.conveyors.forEach((cell, direction) {
      _paintConveyor(canvas, g.cellRect(cell.x, cell.y), direction, ink);
    });
    level.turntables.forEach((cell, sense) {
      final rect = g.cellRect(cell.x, cell.y);
      _paintTurntable(
        canvas,
        rect,
        sense,
        frame.turntableQuarterFor(cell, sense),
        ink,
      );
    });
  }

  /// A steel plate with a curved arrow: which way it turns what drives on.
  ///
  /// Told apart from a belt by shape rather than by colour, the same rule the
  /// rest of the terrain follows. A belt's arrow is straight and says where the
  /// robot is taken; this one is a broken ring and says which way it is pointed.
  /// It is deliberately not a chevron -- that is the dock's.
  void _paintTurntable(
    Canvas canvas,
    Rect cell,
    TurnSense sense,
    int quarter,
    double ink,
  ) {
    final c = cell.width;
    final destination = cell.deflate(c * 0.008);
    final physicalSize = destination.shortestSide * devicePixelRatio;
    final base = sprites.turntable(
      BoardTurntableSprite.base,
      physicalSize: physicalSize,
    );
    final disc = sprites.turntable(
      sense == TurnSense.left
          ? BoardTurntableSprite.left
          : BoardTurntableSprite.right,
      physicalSize: physicalSize,
    );
    if (base != null && disc != null) {
      final paint = Paint()
        ..filterQuality = physicalSize <= 128
            ? FilterQuality.medium
            : FilterQuality.high;
      canvas.drawImageRect(base.image, base.source, destination, paint);
      // The disc turns; the plate it sits in does not. Always a whole number of
      // quarters -- the disc is only ever seen at rest, because the change
      // happens under the robot.
      //
      // [quarter] is already signed: clockwise quarters, which a left plate
      // counts down and a right plate up ([BoardFrame.turntableQuarterTurns]).
      // So it turns the canvas as it is, the same way round as the robot's own
      // angle. Applying the sense here a second time turned a left disc
      // clockwise under a robot turning anticlockwise.
      final angle = math.pi / 2 * quarter;
      canvas
        ..save()
        ..translate(cell.center.dx, cell.center.dy)
        ..rotate(angle)
        ..translate(-cell.center.dx, -cell.center.dy)
        ..drawImageRect(disc.image, disc.source, destination, paint)
        ..restore();
      return;
    }

    // Decode failure keeps a scalable two-part version available.
    final plate = RRect.fromRectAndRadius(
      cell.deflate(c * 0.06),
      Radius.circular(c * 0.12),
    );
    canvas
      ..drawRRect(
        plate,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [palette.beltFill, palette.beltSlat],
          ).createShader(cell),
      )
      ..drawRRect(
        plate,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.0, ink * 0.9)
          ..color = palette.beltEdge,
      );

    final discRect = Rect.fromCircle(center: cell.center, radius: c * 0.365);
    canvas
      ..drawOval(discRect, Paint()..color = palette.beltEdge)
      ..drawOval(
        discRect.deflate(math.max(1, ink)),
        _paintedFill(discRect, palette.beltSlat, light: 0.12, shade: 0.12),
      );

    // Near-closed circular arrow, recessed into the same steel rather than
    // painted. It stands in for the drawn disc only when that art is missing or
    // fails to decode; the drawing, not this geometry, is what ships.
    final centre = cell.center;
    final radius = c * 0.225;
    final sweep = math.pi * 285 / 180;
    final phase = quarter * math.pi / 2;
    final start =
        (sense == TurnSense.right ? math.pi * 0.77 : math.pi * 0.23) + phase;
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.0, c * 0.12)
      ..strokeCap = StrokeCap.round
      ..color = palette.beltEdge;
    canvas.drawArc(
      Rect.fromCircle(center: centre, radius: radius),
      start,
      sense == TurnSense.right ? sweep : -sweep,
      false,
      groove,
    );
    canvas.drawArc(
      Rect.fromCircle(center: centre, radius: radius),
      start,
      sense == TurnSense.right ? sweep : -sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, c * 0.078)
        ..strokeCap = StrokeCap.round
        ..color = palette.beltFill,
    );

    // The head, at the end the ring stops on.
    final endAngle = start + (sense == TurnSense.right ? sweep : -sweep);
    final tip =
        centre + Offset(math.cos(endAngle), math.sin(endAngle)) * radius;
    // Tangent at the tip, in the direction of travel round the ring.
    final along = sense == TurnSense.right
        ? Offset(-math.sin(endAngle), math.cos(endAngle))
        : Offset(math.sin(endAngle), -math.cos(endAngle));
    final across = Offset(-along.dy, along.dx);
    final head = Path()
      ..moveTo(tip.dx + along.dx * c * 0.155, tip.dy + along.dy * c * 0.155)
      ..lineTo(
        tip.dx - along.dx * c * 0.04 + across.dx * c * 0.125,
        tip.dy - along.dy * c * 0.04 + across.dy * c * 0.125,
      )
      ..lineTo(
        tip.dx - along.dx * c * 0.04 - across.dx * c * 0.125,
        tip.dy - along.dy * c * 0.04 - across.dy * c * 0.125,
      )
      ..close();
    canvas.drawPath(head, Paint()..color = palette.beltEdge);
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..scale(0.72)
      ..translate(-centre.dx, -centre.dy)
      ..drawPath(head, Paint()..color = palette.beltFill)
      ..restore();

    // Four small triangular jack points, the accepted E variant.
    for (var stop = 0; stop < 4; stop++) {
      final angle = -math.pi / 2 + stop * math.pi / 2;
      final outward = Offset(math.cos(angle), math.sin(angle));
      final across = Offset(-outward.dy, outward.dx);
      final at = centre + outward * c * 0.335;
      final wedge = Path()
        ..moveTo((at - outward * c * 0.052).dx, (at - outward * c * 0.052).dy)
        ..lineTo(
          (at + outward * c * 0.025 + across * c * 0.052).dx,
          (at + outward * c * 0.025 + across * c * 0.052).dy,
        )
        ..lineTo(
          (at + outward * c * 0.025 - across * c * 0.052).dx,
          (at + outward * c * 0.025 - across * c * 0.052).dy,
        )
        ..close();
      canvas
        ..drawPath(wedge, Paint()..color = palette.beltEdge)
        ..drawPath(
          wedge.shift(Offset(-ink * 0.35, -ink * 0.35)),
          Paint()..color = palette.beltFill,
        );
    }
  }

  void _paintIce(Canvas canvas, Rect cell, double ink) {
    final c = cell.width;
    if (_paintMaterialSprite(
      canvas,
      BoardMaterialSprite.ice,
      cell.deflate(c * 0.008),
      contain: false,
    )) {
      // The selected star fracture remains fixed. Only a very quiet tapered
      // light ribbon moves, so the ice shimmers without crawling under pieces.
      if (frame.moving) {
        final drift = (frame.motion - 0.5) * c * 0.12;
        final ribbon = Path()
          ..moveTo(cell.left + c * (0.13 + drift / c), cell.top + c * 0.27)
          ..quadraticBezierTo(
            cell.left + c * (0.25 + drift / c),
            cell.top + c * 0.13,
            cell.left + c * (0.43 + drift / c),
            cell.top + c * 0.11,
          )
          ..quadraticBezierTo(
            cell.left + c * (0.31 + drift / c),
            cell.top + c * 0.18,
            cell.left + c * (0.15 + drift / c),
            cell.top + c * 0.3,
          )
          ..close();
        canvas
          ..save()
          ..clipRRect(
            RRect.fromRectAndRadius(
              cell.deflate(c * 0.02),
              Radius.circular(c * 0.1),
            ),
          )
          ..drawPath(
            ribbon,
            Paint()..color = palette.iceSheen.withValues(alpha: 0.13),
          )
          ..restore();
      }
      return;
    }
    final r = cell.deflate(c * 0.045);
    final tile = Path()
      ..moveTo(r.left, r.top + c * 0.34)
      ..quadraticBezierTo(
        r.left + c * 0.08,
        r.top + c * 0.08,
        r.left + c * 0.34,
        r.top + c * 0.1,
      )
      ..quadraticBezierTo(
        r.left + c * 0.58,
        r.top - c * 0.015,
        r.right - c * 0.07,
        r.top + c * 0.19,
      )
      ..quadraticBezierTo(
        r.right + c * 0.025,
        r.top + c * 0.43,
        r.right - c * 0.055,
        r.bottom - c * 0.11,
      )
      ..quadraticBezierTo(
        r.left + c * 0.62,
        r.bottom + c * 0.025,
        r.left + c * 0.31,
        r.bottom - c * 0.035,
      )
      ..quadraticBezierTo(
        r.left - c * 0.025,
        r.bottom - c * 0.11,
        r.left,
        r.top + c * 0.34,
      )
      ..close();
    canvas
      ..drawPath(
        tile,
        Paint()
          ..color = palette.iceEdge.withValues(alpha: 0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.2, c * 0.085)
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(
        tile,
        _paintedFill(r, palette.iceFill, light: 0.36, shade: 0.08),
      )
      ..drawPath(
        tile,
        Paint()
          ..color = palette.iceEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.0, ink * 0.58)
          ..strokeJoin = StrokeJoin.round,
      );

    // Two swept highlights slide as a single light reflection while the robot
    // moves. The puddle silhouette and the cracks remain still, so animation
    // reinforces "slick" without making the floor itself wobble.
    final sheen = Paint()
      ..color = palette.iceSheen
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.15, c * 0.047)
      ..strokeCap = StrokeCap.round;
    final drift = frame.moving ? c * (frame.motion - 0.5) * 0.13 : 0.0;
    final cracks = Paint()
      ..color = palette.iceEdge.withValues(alpha: 0.62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.7, ink * 0.3)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..save()
      ..clipPath(tile)
      ..drawLine(
        cell.topLeft + Offset(c * 0.14 + drift, c * 0.34),
        cell.topLeft + Offset(c * 0.47 + drift, c * 0.16),
        sheen,
      )
      ..drawLine(
        cell.topLeft + Offset(c * 0.47 + drift, c * 0.79),
        cell.topLeft + Offset(c * 0.8 + drift, c * 0.56),
        sheen,
      )
      ..drawPath(
        Path()
          ..moveTo(cell.left + c * 0.33, cell.top + c * 0.57)
          ..lineTo(cell.left + c * 0.43, cell.top + c * 0.49)
          ..lineTo(cell.left + c * 0.48, cell.top + c * 0.58)
          ..lineTo(cell.left + c * 0.59, cell.top + c * 0.53)
          ..moveTo(cell.left + c * 0.43, cell.top + c * 0.49)
          ..lineTo(cell.left + c * 0.4, cell.top + c * 0.4)
          ..moveTo(cell.left + c * 0.68, cell.top + c * 0.69)
          ..lineTo(cell.left + c * 0.73, cell.top + c * 0.61)
          ..lineTo(cell.left + c * 0.8, cell.top + c * 0.64),
        cracks,
      )
      ..restore()
      // A fixed upper-left rim catch anchors the ice to the board's light.
      ..drawPath(
        Path()
          ..moveTo(r.left + c * 0.075, r.top + c * 0.29)
          ..quadraticBezierTo(
            r.left + c * 0.15,
            r.top + c * 0.09,
            r.left + c * 0.34,
            r.top + c * 0.1,
          ),
        Paint()
          ..color = palette.iceSheen.withValues(alpha: 0.74)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.75, ink * 0.32)
          ..strokeCap = StrokeCap.round,
      );
  }

  void _paintConveyor(
    Canvas canvas,
    Rect cell,
    Direction direction,
    double ink,
  ) {
    final c = cell.width;
    canvas
      ..save()
      ..translate(cell.center.dx, cell.center.dy)
      ..rotate(_angleFor(direction));
    final localCell = Rect.fromCenter(center: Offset.zero, width: c, height: c);
    if (_paintMaterialSprite(
      canvas,
      BoardMaterialSprite.conveyor,
      localCell.deflate(c * 0.018),
      contain: false,
    )) {
      // The generated belt owns the material and perpendicular arrow. These
      // three faint catches slide north across its five horizontal slats.
      if (frame.moving) {
        final belt = RRect.fromRectAndRadius(
          localCell.deflate(c * 0.1),
          Radius.circular(c * 0.08),
        );
        canvas
          ..save()
          ..clipRRect(belt);
        for (var index = 0; index < 3; index++) {
          final phase = (frame.motion + index / 3) % 1.0;
          final y = c * (0.31 - phase * 0.62);
          canvas.drawLine(
            Offset(-c * 0.3, y),
            Offset(c * (0.12 + index * 0.055), y),
            Paint()
              ..color = const Color(
                0xFFFFFFFF,
              ).withValues(alpha: 0.1 - index * 0.02)
              ..strokeWidth = math.max(0.65, c * (0.012 - index * 0.0015))
              ..strokeCap = StrokeCap.round,
          );
        }
        canvas.restore();
      }
      canvas.restore();
      return;
    }
    final bed = RRect.fromRectAndRadius(
      localCell.deflate(c * 0.055),
      Radius.circular(c * 0.15),
    );
    final belt = RRect.fromRectAndRadius(
      localCell.deflate(c * 0.115),
      Radius.circular(c * 0.095),
    );
    canvas
      ..drawRRect(
        bed,
        _paintedFill(bed.outerRect, palette.beltEdge, light: 0.24, shade: 0.22),
      )
      ..drawRRect(
        belt,
        _paintedFill(
          belt.outerRect,
          palette.beltFill,
          light: 0.14,
          shade: 0.22,
        ),
      )
      ..save()
      ..clipRRect(belt);

    // Dark valleys and narrow upper catches make each moving slat a raised
    // rubber bar. The modulo keeps the spacing seamless at both endpoints.
    const spacing = 0.18;
    final advance = frame.moving ? frame.motion * spacing : 0.0;
    for (var index = -3; index <= 3; index++) {
      final raw = index * spacing + advance;
      final offset = ((raw + 0.45) % 0.9) - 0.45;
      canvas
        ..drawLine(
          Offset(-c * 0.34, c * (offset + 0.012)),
          Offset(c * 0.34, c * (offset + 0.012)),
          Paint()
            ..color = _shaded(palette.beltSlat, 0.32)
            ..strokeWidth = math.max(1.4, c * 0.054)
            ..strokeCap = StrokeCap.round,
        )
        ..drawLine(
          Offset(-c * 0.33, c * (offset - 0.008)),
          Offset(c * 0.33, c * (offset - 0.008)),
          Paint()
            ..color = _lit(palette.beltSlat, 0.28)
            ..strokeWidth = math.max(0.7, c * 0.017)
            ..strokeCap = StrokeCap.round,
        );
    }
    canvas.restore();

    // One shafted enamel arrow, deliberately not the dock's double chevron: a
    // belt imposes direction while a dock asks for a drop.
    final arrow = Paint()
      ..color = palette.beltArrow
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.6, c * 0.075)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final arrowShadow = Paint()
      ..color = _shaded(palette.beltEdge, 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.9, c * 0.084)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final arrowPath = Path()
      ..moveTo(0, c * 0.2)
      ..lineTo(0, -c * 0.14)
      ..moveTo(-c * 0.15, c * 0.02)
      ..lineTo(0, -c * 0.18)
      ..lineTo(c * 0.15, c * 0.02);
    canvas
      ..drawPath(arrowPath.shift(Offset(c * 0.012, c * 0.018)), arrowShadow)
      ..drawPath(arrowPath, arrow);

    // Four fasteners live in the metal side rails, outside the moving rubber.
    for (final dx in <double>[-0.39, 0.39]) {
      for (final dy in <double>[-0.34, 0.34]) {
        final screw = Offset(c * dx, c * dy);
        canvas
          ..drawCircle(
            screw,
            c * 0.028,
            Paint()..color = _shaded(palette.litterMetal, 0.28),
          )
          ..drawCircle(
            screw - Offset(c * 0.006, c * 0.007),
            c * 0.009,
            Paint()..color = _lit(palette.litterMetal, 0.55),
          );
      }
    }
    canvas
      ..restore()
      ..drawRRect(
        RRect.fromRectAndRadius(
          cell.deflate(c * 0.055),
          Radius.circular(c * 0.15),
        ),
        Paint()
          ..color = palette.beltEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.0, ink * 0.66),
      );
  }

  static double _angleFor(Direction direction) => switch (direction) {
    Direction.north => 0,
    Direction.east => math.pi / 2,
    Direction.south => math.pi,
    Direction.west => -math.pi / 2,
  };

  /// A floor of laid tiles. The checker is not decoration: counting cells is
  /// the core planning act, and alternating tiles make a run of four countable
  /// at a glance. The reference keeps it too -- measured, its tiles alternate
  /// #F5D597 and #EAC177 -- so the alternation stays and only the treatment
  /// changes.
  ///
  /// Tiles are laid over one shared frame-colour backing rather than ruled
  /// with independent lines. Their 1.25%-of-cell gap is therefore identical
  /// on every straight run. Each tile carries its own marble mottling, sparse
  /// cracks and shallow upper-left relief in the raster art.
  void _paintFloor(Canvas canvas, BoardGeometry g, LevelDefinition level) {
    // The seam shows through from underneath, so the tiles are inset over it
    // rather than the gap being stroked on top.
    canvas.drawRect(g.plate, Paint()..color = palette.cellSeam);

    // The accepted 512 px 3x3 reference has a 472 px inner field:
    // 3 * 156 px tiles + 2 * 2 px joins. Preserve that 2/160 ratio and use a
    // single backing colour, so no independent rounding can create unequal
    // seams. One logical pixel is the phone-size floor.
    final gap = floorGapForCell(g.cell);
    final ink = math.max(0.35, g.cell * 0.004);
    final radius = Radius.circular(g.cell * 0.03);
    for (var y = 0; y < level.height; y++) {
      for (var x = 0; x < level.width; x++) {
        final rect = g.cellRect(x, y).deflate(gap / 2);
        final color = (x + y).isEven ? palette.cell : palette.cellAlt;
        final tile = RRect.fromRectAndRadius(rect, radius);

        // The ink sits between the tiles, not on them: a ring under the face
        // rather than a stroke over it, so a drawn tile and a painted one get
        // the same join and neither carries an edge of its own.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rect.inflate(ink),
            Radius.circular(g.cell * 0.03 + ink),
          ),
          Paint()..color = palette.cellJoin,
        );

        // A drawn tile owns its stone texture and shallow material relief, but
        // never its join. Clip it into the shared rounded geometry so the
        // backing above remains the only source of seam width and colour.
        final sprite = sprites.floor(_floorVariant(x, y));
        if (sprite != null) {
          canvas.save();
          canvas.clipRRect(tile);
          canvas.drawImageRect(
            sprite,
            Rect.fromLTWH(
              0,
              0,
              sprite.width.toDouble(),
              sprite.height.toDouble(),
            ),
            rect,
            Paint()
              ..isAntiAlias = false
              ..filterQuality = FilterQuality.none,
          );
          canvas.restore();
          continue;
        }
        canvas.drawRRect(
          tile,
          // The face itself is flat: across the five clean reference cells the
          // top sixth to bottom sixth difference is under three levels and,
          // where it exists, lighter at the bottom. The 15.9 recorded here
          // earlier was the seam-to-face difference, not a bevel.
          _paintedFill(rect, color, light: 0.10, shade: 0.12),
        );
        _paintFallbackTileRelief(canvas, tile, color);
      }
    }
  }

  @visibleForTesting
  static double floorGapForCell(double cell) => math.max(1.0, cell * 0.0125);

  /// Minimal fallback when raster art has not loaded. Production tiles bake
  /// this light into the pixels; drawing it twice would make them look padded.
  void _paintFallbackTileRelief(Canvas canvas, RRect tile, Color color) {
    final rect = tile.outerRect;
    final band = rect.width * 0.055;
    canvas
      ..save()
      ..clipRRect(tile)
      ..drawRect(
        Rect.fromLTWH(rect.left, rect.top, rect.width, band),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              _lit(color, 0.2).withValues(alpha: 0.8),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTWH(rect.left, rect.top, rect.width, band)),
      )
      ..drawRect(
        Rect.fromLTWH(rect.left, rect.top, band, rect.height),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              _lit(color, 0.18).withValues(alpha: 0.72),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTWH(rect.left, rect.top, band, rect.height)),
      )
      ..drawRect(
        Rect.fromLTWH(rect.left, rect.bottom - band, rect.width, band),
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  _shaded(color, 0.22).withValues(alpha: 0.82),
                  color.withValues(alpha: 0),
                ],
              ).createShader(
                Rect.fromLTWH(rect.left, rect.bottom - band, rect.width, band),
              ),
      )
      ..drawRect(
        Rect.fromLTWH(rect.right - band, rect.top, band, rect.height),
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
                colors: [
                  _shaded(color, 0.2).withValues(alpha: 0.78),
                  color.withValues(alpha: 0),
                ],
              ).createShader(
                Rect.fromLTWH(rect.right - band, rect.top, band, rect.height),
              ),
      )
      ..restore();
  }

  /// Which drawn tile this cell gets.
  ///
  /// Deterministic in the coordinates and masked to 32 bits throughout, for the
  /// same reason the decor is: dart2js integers are doubles, and an unmasked
  /// hash drifts between web and mobile. A level once had two different floors
  /// depending on the platform, and that is a whole evening nobody gets back.
  ///
  /// The parity is preserved deliberately. Light and dark tiles alternate
  /// because counting cells is the core planning act, so an even cell must draw
  /// an even-indexed sprite: the sheet is ordered light, dark, light, dark.
  @visibleForTesting
  static int floorVariant(int x, int y) => _floorVariant(x, y);

  static int _floorVariant(int x, int y) {
    var hash = (0x9E3779B9 ^ ((x * 0x85EBCA6B) & 0xFFFFFFFF)) & 0xFFFFFFFF;
    hash = (hash ^ ((y * 0xC2B2AE35) & 0xFFFFFFFF)) & 0xFFFFFFFF;
    hash ^= (hash << 13) & 0xFFFFFFFF;
    hash ^= hash >> 17;
    hash ^= (hash << 5) & 0xFFFFFFFF;
    // Three of each tone, interleaved, so parity survives the shuffle.
    return ((hash >> 8) % 3) * 2 + ((x + y).isEven ? 0 : 1);
  }

  // Do not synthesize extra stone grain here. The accepted 512 px floor assets
  // already contain the calibrated marble variation, sparse cracks and relief;
  // procedural noise at paint time would destroy their quiet surface.

  /// Ambient floor detail, drawn before everything that matters so a route,
  /// a prop or the robot always covers it rather than competing with it.
  void _paintDecor(Canvas canvas, BoardGeometry g) {
    for (final item in frame.decor.items) {
      final at =
          g.center(item.cell.x, item.cell.y) +
          Offset(g.cell * item.dx, g.cell * item.dy);
      switch (item.kind) {
        case DecorKind.paper:
          _paintPaper(
            canvas,
            g,
            at,
            item.variant,
            flattened: paperIsFlattened(frame.trail, item.cell),
          );
        case DecorKind.bolt:
          final robot = Offset(frame.pose.x, frame.pose.y);
          _paintBolt(
            canvas,
            g,
            at + boltBuzz(cell: item.cell, robot: robot, cellSize: g.cell),
            angle: boltRattleAngle(cell: item.cell, robot: robot),
          );
        case DecorKind.critter:
          // Given the item rather than a position: where a critter is depends
          // on where the robot is.
          _paintCritter(canvas, g, item);
      }
    }
  }

  /// The route is already the playback's ordered set of visited cells. A paper
  /// ball therefore needs no simulation state of its own: once its cell enters
  /// the route, the robot has run over it and the flat raster remains for the
  /// rest of that playback.
  @visibleForTesting
  static bool paperIsFlattened(
    List<GridPosition> trail,
    GridPosition paperCell,
  ) => trail.contains(paperCell);

  void _paintPaper(
    Canvas canvas,
    BoardGeometry g,
    Offset at,
    int variant, {
    required bool flattened,
  }) {
    final c = g.cell;
    final ink = math.max(1.1, c * 0.024);
    final angle = switch (variant % 3) {
      0 => -0.16,
      1 => 0.08,
      _ => 0.21,
    };
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(angle);
    if (flattened) {
      final side = c * 0.44;
      final sprite = sprites.flattenedPaper(
        physicalSize: side * devicePixelRatio,
      );
      if (sprite != null) {
        canvas
          ..drawOval(
            Rect.fromCenter(
              center: Offset(0, c * 0.055),
              width: c * 0.37,
              height: c * 0.055,
            ),
            Paint()..color = palette.shadow.withValues(alpha: 0.34),
          )
          ..drawImageRect(
            sprite.image,
            sprite.source,
            Rect.fromCenter(center: Offset.zero, width: side, height: side),
            Paint()..filterQuality = FilterQuality.medium,
          )
          ..restore();
        return;
      }
      canvas.restore();
      _paintFlattenedPaperFallback(canvas, at, c, ink, angle);
      return;
    }
    if (_paintMaterialSprite(
      canvas,
      BoardMaterialSprite.paper,
      Rect.fromCenter(center: Offset.zero, width: c * 0.36, height: c * 0.36),
    )) {
      canvas.restore();
      return;
    }
    canvas.restore();
    final ball = Path()
      ..moveTo(-c * 0.14, c * 0.02)
      ..quadraticBezierTo(-c * 0.15, -c * 0.075, -c * 0.065, -c * 0.11)
      ..lineTo(c * 0.015, -c * 0.145)
      ..quadraticBezierTo(c * 0.125, -c * 0.115, c * 0.115, -c * 0.025)
      ..lineTo(c * 0.145, c * 0.035)
      ..quadraticBezierTo(c * 0.055, c * 0.13, -c * 0.045, c * 0.09)
      ..close();
    final bounds = Rect.fromCenter(
      center: Offset.zero,
      width: c * 0.31,
      height: c * 0.3,
    );
    final lowerFacet = Path()
      ..moveTo(-c * 0.14, c * 0.02)
      ..lineTo(-c * 0.045, c * 0.09)
      ..quadraticBezierTo(c * 0.055, c * 0.13, c * 0.145, c * 0.035)
      ..lineTo(c * 0.035, c * 0.018)
      ..close();
    final tornFlap = Path()
      ..moveTo(c * 0.015, -c * 0.145)
      ..lineTo(c * 0.075, -c * 0.115)
      ..lineTo(c * 0.045, -c * 0.055)
      ..lineTo(-c * 0.012, -c * 0.08)
      ..close();
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: at + Offset(c * 0.018, c * 0.105),
          width: c * 0.29,
          height: c * 0.065,
        ),
        Paint()..color = palette.shadow,
      )
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(angle)
      ..drawPath(
        ball,
        _paintedFill(bounds, palette.litterPaper, light: 0.22, shade: 0.12),
      )
      ..drawPath(
        lowerFacet,
        Paint()..color = _shaded(palette.litterPaper, 0.17),
      )
      ..drawPath(tornFlap, Paint()..color = _lit(palette.litterPaper, 0.34))
      ..drawPath(
        ball,
        Paint()
          ..color = palette.wallEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = ink
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(
        Path()
          ..moveTo(-c * 0.105, -c * 0.055)
          ..lineTo(-c * 0.018, c * 0.005)
          ..lineTo(c * 0.075, -c * 0.065)
          ..moveTo(-c * 0.018, c * 0.005)
          ..lineTo(-c * 0.035, c * 0.075)
          ..moveTo(c * 0.015, -c * 0.08)
          ..lineTo(c * 0.055, -c * 0.015)
          ..lineTo(c * 0.12, c * 0.035),
        Paint()
          ..color = palette.wallEdge.withValues(alpha: 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = ink * 0.58
          ..strokeCap = StrokeCap.round,
      )
      // Upper-left catches beside two creases turn scribbles into folded paper.
      ..drawPath(
        Path()
          ..moveTo(-c * 0.095, -c * 0.067)
          ..lineTo(-c * 0.02, -c * 0.009)
          ..moveTo(c * 0.026, -c * 0.088)
          ..lineTo(c * 0.062, -c * 0.025),
        Paint()
          ..color = _lit(palette.litterPaper, 0.48).withValues(alpha: 0.82)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.65, ink * 0.42)
          ..strokeCap = StrokeCap.round,
      )
      ..restore();
  }

  void _paintFlattenedPaperFallback(
    Canvas canvas,
    Offset at,
    double c,
    double ink,
    double angle,
  ) {
    final sheet = Path()
      ..moveTo(-c * 0.19, -c * 0.08)
      ..lineTo(-c * 0.07, -c * 0.17)
      ..lineTo(c * 0.11, -c * 0.14)
      ..lineTo(c * 0.2, -c * 0.025)
      ..lineTo(c * 0.13, c * 0.15)
      ..lineTo(-c * 0.055, c * 0.17)
      ..lineTo(-c * 0.18, c * 0.07)
      ..close();
    final lowerLayer = Path()
      ..moveTo(-c * 0.18, c * 0.07)
      ..lineTo(-c * 0.055, c * 0.17)
      ..lineTo(c * 0.13, c * 0.15)
      ..lineTo(c * 0.16, c * 0.09)
      ..lineTo(-c * 0.04, c * 0.115)
      ..close();
    final edge = Paint()
      ..color = palette.wallEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = ink
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: at + Offset(0, c * 0.055),
          width: c * 0.37,
          height: c * 0.055,
        ),
        Paint()..color = palette.shadow.withValues(alpha: 0.34),
      )
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(angle)
      ..drawPath(
        sheet,
        _paintedFill(
          Rect.fromCenter(
            center: Offset.zero,
            width: c * 0.4,
            height: c * 0.34,
          ),
          palette.litterPaper,
          light: 0.24,
          shade: 0.1,
        ),
      )
      ..drawPath(
        lowerLayer,
        Paint()..color = _shaded(palette.litterPaper, 0.14),
      )
      ..drawPath(sheet, edge)
      ..drawPath(
        Path()
          ..moveTo(-c * 0.13, -c * 0.07)
          ..lineTo(c * 0.08, c * 0.11)
          ..moveTo(-c * 0.045, -c * 0.145)
          ..lineTo(c * 0.03, c * 0.12)
          ..moveTo(c * 0.14, -c * 0.055)
          ..lineTo(-c * 0.06, c * 0.11),
        Paint()
          ..color = palette.wallEdge.withValues(alpha: 0.34)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.65, ink * 0.52)
          ..strokeCap = StrokeCap.round,
      )
      ..restore();
  }

  /// A dropped bolt with its nut beside it.
  ///
  /// This used to be a tin can, and at the size a cell actually gets on a phone
  /// a can is a pale lozenge with a dark end — which reads as a cigarette butt,
  /// not as litter on a depot floor. A hex head on a shaft survives being a few
  /// pixels wide, because the silhouette itself is the recognisable part.
  void _paintBolt(
    Canvas canvas,
    BoardGeometry g,
    Offset at, {
    required double angle,
  }) {
    final c = g.cell;
    final ink = math.max(1.0, c * 0.024);
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(-0.22 + angle);
    if (_paintMaterialSprite(
      canvas,
      BoardMaterialSprite.steel,
      Rect.fromCenter(center: Offset.zero, width: c * 0.48, height: c * 0.4),
    )) {
      canvas.restore();
      return;
    }
    canvas.restore();
    final metalBounds = Rect.fromCenter(
      center: Offset.zero,
      width: c * 0.46,
      height: c * 0.32,
    );
    final metal = _paintedFill(
      metalBounds,
      palette.litterMetal,
      light: 0.32,
      shade: 0.18,
    );
    final edge = Paint()
      ..color = palette.wallEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = ink
      ..strokeJoin = StrokeJoin.round;

    canvas
      ..drawOval(
        Rect.fromCenter(
          center: at + Offset(0, c * 0.09),
          width: c * 0.42,
          height: c * 0.085,
        ),
        Paint()..color = palette.shadow,
      )
      ..save()
      // Dropped, not laid out: a few degrees off level is the whole difference.
      ..translate(at.dx, at.dy)
      ..rotate(-0.22 + angle);

    const origin = Offset.zero;
    final headCentre = origin + Offset(-c * 0.105, c * 0.035);
    final shaft = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        headCentre.dx + c * 0.035,
        headCentre.dy - c * 0.034,
        c * 0.205,
        headCentre.dy + c * 0.034,
      ),
      Radius.circular(c * 0.012),
    );
    final head = _hexagon(headCentre, c * 0.078);
    final nutCentre = origin + Offset(c * 0.07, -c * 0.1);
    final nutRadius = c * 0.074;
    final nut = _hexagon(nutCentre, nutRadius);
    final nutBounds = Rect.fromCircle(center: nutCentre, radius: nutRadius);

    canvas
      ..drawRRect(shaft, metal)
      ..drawRRect(shaft, edge)
      // Repeated oblique valleys are the thread relief. Their lit companions
      // sit one pixel up-left, keeping the shaft steel rather than striped.
      ..drawPath(
        Path()
          ..moveTo(-c * 0.035, headCentre.dy - c * 0.034)
          ..lineTo(-c * 0.015, headCentre.dy + c * 0.034)
          ..moveTo(c * 0.012, headCentre.dy - c * 0.034)
          ..lineTo(c * 0.032, headCentre.dy + c * 0.034)
          ..moveTo(c * 0.059, headCentre.dy - c * 0.034)
          ..lineTo(c * 0.079, headCentre.dy + c * 0.034)
          ..moveTo(c * 0.106, headCentre.dy - c * 0.034)
          ..lineTo(c * 0.126, headCentre.dy + c * 0.034)
          ..moveTo(c * 0.153, headCentre.dy - c * 0.034)
          ..lineTo(c * 0.173, headCentre.dy + c * 0.034),
        Paint()
          ..color = _shaded(palette.litterMetal, 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.65, ink * 0.55),
      )
      ..drawLine(
        Offset(-c * 0.045, headCentre.dy - c * 0.018),
        Offset(c * 0.18, headCentre.dy - c * 0.018),
        Paint()
          ..color = _lit(palette.litterMetal, 0.62).withValues(alpha: 0.78)
          ..strokeWidth = math.max(0.65, ink * 0.48)
          ..strokeCap = StrokeCap.round,
      )
      ..drawPath(head, metal)
      ..drawPath(head, edge)
      ..drawLine(
        headCentre + Offset(-c * 0.035, -c * 0.02),
        headCentre + Offset(c * 0.036, c * 0.02),
        Paint()
          ..color = _shaded(palette.litterMetal, 0.45)
          ..strokeWidth = math.max(0.7, ink * 0.62)
          ..strokeCap = StrokeCap.round,
      )
      ..drawPath(
        nut,
        _paintedFill(nutBounds, palette.litterMetal, light: 0.3, shade: 0.24),
      )
      ..drawPath(nut, edge)
      // Two facets with different values retain the hexagon below phone scale.
      ..drawPath(
        Path()
          ..moveTo(nutCentre.dx, nutCentre.dy)
          ..lineTo(
            nutCentre.dx + math.cos(math.pi / 6) * nutRadius,
            nutCentre.dy + math.sin(math.pi / 6) * nutRadius,
          )
          ..lineTo(
            nutCentre.dx + math.cos(math.pi / 2) * nutRadius,
            nutCentre.dy + math.sin(math.pi / 2) * nutRadius,
          )
          ..close(),
        Paint()..color = _shaded(palette.litterMetal, 0.2),
      )
      ..drawPath(
        Path()
          ..moveTo(nutCentre.dx, nutCentre.dy)
          ..lineTo(
            nutCentre.dx + math.cos(math.pi * 7 / 6) * nutRadius,
            nutCentre.dy + math.sin(math.pi * 7 / 6) * nutRadius,
          )
          ..lineTo(
            nutCentre.dx + math.cos(math.pi * 3 / 2) * nutRadius,
            nutCentre.dy + math.sin(math.pi * 3 / 2) * nutRadius,
          )
          ..close(),
        Paint()
          ..color = _lit(palette.litterMetal, 0.42).withValues(alpha: 0.72),
      )
      ..drawCircle(nutCentre, c * 0.029, Paint()..color = palette.wallEdge)
      ..drawArc(
        Rect.fromCircle(center: nutCentre, radius: c * 0.023),
        math.pi * 0.86,
        math.pi * 0.72,
        false,
        Paint()
          ..color = _lit(palette.litterMetal, 0.58)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.65, ink * 0.48)
          ..strokeCap = StrokeCap.round,
      )
      // Sparse wear: one steel nick and one dark rub on the softer brass.
      ..drawLine(
        Offset(c * 0.13, headCentre.dy + c * 0.015),
        Offset(c * 0.165, headCentre.dy + c * 0.005),
        Paint()
          ..color = _lit(palette.litterMetal, 0.56)
          ..strokeWidth = math.max(0.6, ink * 0.38)
          ..strokeCap = StrokeCap.round,
      )
      ..drawLine(
        nutCentre + Offset(-c * 0.047, c * 0.028),
        nutCentre + Offset(-c * 0.018, c * 0.046),
        Paint()
          ..color = _shaded(palette.litterMetal, 0.38)
          ..strokeWidth = math.max(0.6, ink * 0.4)
          ..strokeCap = StrokeCap.round,
      )
      ..restore();
  }

  /// A flat-topped hexagon, for bolt heads and nuts.
  static Path _hexagon(Offset centre, double radius) {
    final path = Path();
    for (var corner = 0; corner < 6; corner++) {
      final angle = math.pi / 6 + corner * math.pi / 3;
      final point =
          centre + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
      if (corner == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  /// How far a loose bolt is shaken off its resting place, this frame.
  ///
  /// The phase comes from where the robot *is*, not from a clock, so the bolt
  /// rattles while the robot rolls and goes still the moment it stops — which
  /// is what a loose bolt on a floor actually does, and it costs no ticker and
  /// cannot drift out of step with playback. Each bolt gets its own phase
  /// offset from its cell, so two of them never buzz in unison.
  @visibleForTesting
  static Offset boltBuzz({
    required GridPosition cell,
    required Offset robot,
    required double cellSize,
  }) {
    final distance =
        (Offset(cell.x.toDouble(), cell.y.toDouble()) - robot).distance;
    if (distance >= _boltRange) {
      return Offset.zero;
    }
    final strength = (1 - distance / _boltRange).clamp(0.0, 1.0);
    // Deliberately unrelated multipliers: a round frequency would beat against
    // the cell grid and turn a rattle into a march.
    final phase = robot.dx * 7.3 + robot.dy * 11.7 + cell.x + cell.y * 3;
    final travel = cellSize * 0.018 * strength * strength;
    return Offset(
      math.sin(phase * math.pi * 2) * travel,
      math.cos(phase * math.pi * 3.1) * travel * 0.6,
    );
  }

  /// A tiny roll coupled to [boltBuzz]. Translation alone looks like a UI
  /// vibration; changing the dropped angle makes the threaded shaft feel loose.
  @visibleForTesting
  static double boltRattleAngle({
    required GridPosition cell,
    required Offset robot,
  }) {
    final distance =
        (Offset(cell.x.toDouble(), cell.y.toDouble()) - robot).distance;
    if (distance >= _boltRange) {
      return 0;
    }
    final strength = (1 - distance / _boltRange).clamp(0.0, 1.0);
    final phase = robot.dx * 7.3 + robot.dy * 11.7 + cell.x + cell.y * 3;
    return math.sin(phase * math.pi * 2.35) * 0.075 * strength * strength;
  }

  /// How close the robot gets, in cells, before the bolts start to rattle.
  static const _boltRange = 1.4;

  /// How close the robot gets, in cells, before a critter bothers to move.
  static const _critterAlarm = 1.15;

  /// The direction the robot is travelling, taken from the route it has walked
  /// rather than from its facing.
  ///
  /// The facing swings while the robot turns on the spot, and a critter that
  /// re-planned its escape mid-turn would teleport. The trail gains its next
  /// cell the moment a move begins and holds still through a turn, so it gives
  /// a heading that only changes when the robot actually goes somewhere.
  Offset get _travel {
    final trail = frame.trail;
    if (trail.length < 2) {
      return _cardinal(frame.pose.facing);
    }
    final to = trail[trail.length - 1];
    final from = trail[trail.length - 2];
    return _cardinal(
      Offset((to.x - from.x).toDouble(), (to.y - from.y).toDouble()),
    );
  }

  /// A critter's home corner, and where it runs to when the robot comes near.
  ///
  /// All of it is derived from the robot's interpolated position, so it needs
  /// no clock of its own and cannot drift out of step with playback.
  Offset _critterPosition(BoardGeometry g, DecorItem item) {
    final home = Offset(item.cell.x + item.dx, item.cell.y + item.dy);
    final robot = Offset(frame.pose.x, frame.pose.y);
    // Measured from the centre of the cell, not from the critter's own corner:
    // the corner offset would flip the dominant axis as the robot closed in,
    // and the critter would change its mind mid-scuttle.
    final distance =
        (Offset(item.cell.x.toDouble(), item.cell.y.toDouble()) - robot)
            .distance;
    if (distance >= _critterAlarm) {
      return g.center(home.dx, home.dy);
    }
    final refuge = critterEscape(
      level: frame.level,
      parcel: frame.parcelPosition,
      cell: item.cell,
      robot: robot,
      travel: _travel,
    );
    if (refuge == null) {
      // Cornered: nowhere to go, so it stays and the player watches it not
      // move, which is also what a real one does.
      return g.center(home.dx, home.dy);
    }
    final urgency = (1 - distance / _critterAlarm).clamp(0.0, 1.0);
    final eased = critterPace(item.variant, urgency);
    final target = _nearestCorner(refuge, home);
    return g.center(
      home.dx + (target.dx - home.dx) * eased,
      home.dy + (target.dy - home.dy) * eased,
    );
  }

  /// How a critter spends its dash, by temperament.
  ///
  /// One curve for every spider would read as one spider drawn three times.
  /// The variant a critter is born with picks between three, and they are the
  /// three anyone has watched an insect do: bolt at the first sign and coast,
  /// freeze and then panic, or barely bother. It costs one `switch` and it is
  /// most of the difference between decoration and something alive.
  @visibleForTesting
  static double critterPace(int variant, double urgency) {
    switch (variant % 3) {
      case 0:
        // Bolts, then coasts.
        return Curves.easeOutCubic.transform(urgency);
      case 1:
        // Holds still, then panics.
        return Curves.easeInCubic.transform(urgency);
      default:
        // Can hardly be bothered, and never gets all the way there.
        return Curves.easeInOut.transform(urgency) * 0.4;
    }
  }

  /// The cell a critter standing on [cell] scuttles into, or `null` when it is
  /// boxed in and stays put.
  ///
  /// It picks the neighbour the way an animal would: away from the robot,
  /// except that "away" along the robot's own heading is not away at all — it
  /// is staying in front of the thing. So when the robot bears down the
  /// critter's own axis, and when it drives right over the square, the escape
  /// is out behind it. A wall that way sends the critter sideways instead.
  @visibleForTesting
  static GridPosition? critterEscape({
    required LevelDefinition level,
    required GridPosition? parcel,
    required GridPosition cell,
    required Offset robot,
    required Offset travel,
  }) {
    final away = Offset(cell.x.toDouble(), cell.y.toDouble()) - robot;
    final back = Offset(-travel.dx, -travel.dy);
    var flee = away.distance < 0.001 ? back : _cardinal(away);
    if (flee.dx * travel.dx + flee.dy * travel.dy > 0) {
      flee = back;
    }
    double gap(Offset step) {
      return (Offset(cell.x + step.dx, cell.y + step.dy) - robot)
          .distanceSquared;
    }

    // Last resorts, furthest from the robot first, with a fixed tie-break so
    // two equally good escapes never swap between frames.
    final rest = [..._steps]
      ..sort((a, b) {
        final byGap = gap(b).compareTo(gap(a));
        if (byGap != 0) {
          return byGap;
        }
        return _steps.indexOf(a).compareTo(_steps.indexOf(b));
      });

    for (final direction in <Offset>[flee, back, ...rest]) {
      final neighbour = GridPosition(
        cell.x + direction.dx.round(),
        cell.y + direction.dy.round(),
      );
      // Terrain is fine to stand on; a wall or a balloon is not, and neither
      // is a square the player is meant to be reading — a spider sitting on
      // the dock is clutter on the one cell that matters.
      if (level.contains(neighbour) &&
          !level.walls.contains(neighbour) &&
          !level.balloons.contains(neighbour) &&
          neighbour != level.dockPosition &&
          neighbour != parcel) {
        return neighbour;
      }
    }
    return null;
  }

  /// The four ways off a square, so a blocked critter has somewhere left to try.
  static const _steps = <Offset>[
    Offset(1, 0),
    Offset(-1, 0),
    Offset(0, 1),
    Offset(0, -1),
  ];

  /// The dominant axis of [direction], as a unit step on the grid.
  static Offset _cardinal(Offset direction) {
    if (direction.dx.abs() >= direction.dy.abs()) {
      return Offset(direction.dx.isNegative ? -1 : 1, 0);
    }
    return Offset(0, direction.dy.isNegative ? -1 : 1);
  }

  /// The corner of [cell] closest to [from], in cell coordinates.
  static Offset _nearestCorner(GridPosition cell, Offset from) {
    const inset = 0.32;
    var best = Offset(cell.x - inset, cell.y - inset);
    var bestDistance = double.infinity;
    for (final dx in <double>[-inset, inset]) {
      for (final dy in <double>[-inset, inset]) {
        final corner = Offset(cell.x + dx, cell.y + dy);
        final distance = (corner - from).distanceSquared;
        if (distance < bestDistance) {
          bestDistance = distance;
          best = corner;
        }
      }
    }
    return best;
  }

  void _paintCritter(Canvas canvas, BoardGeometry g, DecorItem item) {
    final c = g.cell;
    final pos = _critterPosition(g, item);
    final home = g.center(item.cell.x + item.dx, item.cell.y + item.dy);
    final travel = pos - home;
    final running = (travel.distance / (c * 0.35)).clamp(0.0, 1.0);
    final stride =
        math.sin((frame.motion * 6 + item.variant * 0.37) * math.pi) *
        c *
        0.025 *
        running;
    final heading = travel.distance > c * 0.02
        ? math.atan2(travel.dy, travel.dx)
        : (item.variant % 8) * math.pi / 4 - math.pi / 8;

    final ink = math.max(0.9, c * 0.019);
    final legPath = Path();
    for (final side in <double>[-1, 1]) {
      for (var leg = 0; leg < 4; leg++) {
        final baseX = c * (-0.055 + leg * 0.035);
        final alternating = (leg + item.variant).isEven ? stride : -stride;
        final joint = Offset(
          baseX + c * (leg - 1.5) * 0.022,
          side * c * (0.078 + leg * 0.006) + alternating * side,
        );
        final tip = Offset(
          baseX + c * (leg - 1.5) * 0.05,
          side * c * (0.145 + leg * 0.004) - alternating * side * 0.32,
        );
        legPath
          ..moveTo(baseX, side * c * 0.035)
          ..lineTo(joint.dx, joint.dy)
          ..lineTo(tip.dx, tip.dy);
      }
    }
    final legs = Paint()
      ..color = palette.critter
      ..style = PaintingStyle.stroke
      ..strokeWidth = ink
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: pos + Offset(c * 0.012, c * 0.07),
          width: c * 0.28,
          height: c * 0.055,
        ),
        Paint()..color = palette.shadow,
      )
      ..save()
      ..translate(pos.dx, pos.dy)
      ..rotate(heading)
      ..drawPath(legPath, legs)
      ..drawPath(
        legPath.shift(Offset(-c * 0.004, -c * 0.004)),
        Paint()
          ..color = _lit(palette.critter, 0.34).withValues(alpha: 0.66)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.55, ink * 0.34)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawOval(
        Rect.fromCenter(
          center: Offset(-c * 0.035, 0),
          width: c * 0.145,
          height: c * 0.12,
        ),
        _paintedFill(
          Rect.fromCenter(
            center: Offset(-c * 0.035, 0),
            width: c * 0.145,
            height: c * 0.12,
          ),
          palette.critter,
          light: 0.2,
          shade: 0.12,
        ),
      )
      ..drawCircle(
        Offset(c * 0.065, 0),
        c * 0.05,
        _paintedFill(
          Rect.fromCircle(center: Offset(c * 0.065, 0), radius: c * 0.05),
          _lit(palette.critter, 0.06),
          light: 0.18,
          shade: 0.12,
        ),
      )
      ..drawOval(
        Rect.fromCenter(
          center: Offset(-c * 0.062, -c * 0.027),
          width: c * 0.058,
          height: c * 0.026,
        ),
        Paint()..color = _lit(palette.critter, 0.48).withValues(alpha: 0.72),
      )
      // Four eyes remain a spider cue when the eight legs merge at phone size.
      ..drawCircle(
        Offset(c * 0.092, -c * 0.021),
        c * 0.012,
        Paint()..color = palette.robotEye,
      )
      ..drawCircle(
        Offset(c * 0.092, c * 0.021),
        c * 0.012,
        Paint()..color = palette.robotEye,
      )
      ..drawCircle(
        Offset(c * 0.071, -c * 0.032),
        c * 0.0065,
        Paint()..color = _lit(palette.critter, 0.7),
      )
      ..drawCircle(
        Offset(c * 0.071, c * 0.032),
        c * 0.0065,
        Paint()..color = _lit(palette.critter, 0.7),
      )
      // Short pedipalps give the front a direction even when the spider rests.
      ..drawLine(
        Offset(c * 0.09, -c * 0.028),
        Offset(c * 0.13, -c * 0.052),
        legs,
      )
      ..drawLine(Offset(c * 0.09, c * 0.028), Offset(c * 0.13, c * 0.052), legs)
      ..restore();
  }

  /// Shifts a parcel that shares the robot's cell towards the middle of the
  /// board, so it peeks out from behind the chassis without leaving the plate.
  Offset _peekOffset(
    BoardGeometry g,
    LevelDefinition level,
    GridPosition parcel,
  ) {
    final dx = parcel.x == 0 ? 1.0 : -1.0;
    final dy = parcel.y == 0 ? 1.0 : -1.0;
    return Offset(g.cell * 0.25 * dx, g.cell * 0.25 * dy);
  }

  /// A block with a lit top face, a shaded front face and one ink line around
  /// the pair. This is the shape language every solid object shares.
  void _paintBlock(
    Canvas canvas,
    Rect rect,
    double relief,
    double radius,
    double ink, {
    required Color top,
    required Color front,
    required Color edge,
    bool castsShadow = true,
  }) {
    final bodyHeight = rect.height - relief;
    final frontRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(rect.left, rect.top + relief, rect.width, bodyHeight),
      Radius.circular(radius),
    );
    final topRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(rect.left, rect.top, rect.width, bodyHeight),
      Radius.circular(radius),
    );
    final silhouette = Path.combine(
      PathOperation.union,
      Path()..addRRect(frontRect),
      Path()..addRRect(topRect),
    );
    final line = Paint()
      ..color = edge
      ..style = PaintingStyle.stroke
      ..strokeWidth = ink;
    if (castsShadow) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(rect.center.dx, rect.bottom + relief * 0.18),
          width: rect.width * 0.92,
          height: relief * 0.7,
        ),
        Paint()..color = palette.shadow,
      );
    }
    canvas
      ..drawRRect(
        frontRect,
        _paintedFill(frontRect.outerRect, front, light: 0.08, shade: 0.22),
      )
      ..drawRRect(topRect, _paintedFill(topRect.outerRect, top))
      // The lit upper face needs its own complete contour. Relying only on the
      // union silhouette made the parcel and wall lose their upper boundary.
      ..drawRRect(topRect, line)
      ..drawPath(silhouette, line)
      ..drawLine(
        Offset(topRect.left + radius, topRect.top + ink * 0.7),
        Offset(topRect.right - radius, topRect.top + ink * 0.7),
        Paint()
          ..color = _lit(top, 0.42).withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.8, ink * 0.45)
          ..strokeCap = StrokeCap.round,
      );
  }

  /// A balloon: one bump bursts it and the robot stays put, so the cell is
  /// open on the next `forward`.
  ///
  /// It has to read as *not a wall* before the player drives into it, or the
  /// mechanic is a trap rather than a tool. Nothing else on the board is round,
  /// nothing else is drawn with a highlight, and nothing else floats clear of
  /// the floor on a string — three cues that survive greyscale, where a wall's
  /// mortar courses and a balloon's sheen could not be confused.
  void _paintBalloon(
    Canvas canvas,
    BoardGeometry g,
    GridPosition position,
    double ink,
  ) {
    final cell = g.cellRect(position.x, position.y);
    final c = g.cell;
    final animated = frame.moving || frame.turning;
    final phase = animated ? frame.motion : 1.0;
    final wave = math.sin(
      (phase + position.x * 0.19 + position.y * 0.13) * math.pi * 2,
    );
    final centre =
        cell.center +
        Offset(wave * c * 0.018, -c * 0.06 - wave.abs() * c * 0.012);
    final line = Paint()
      ..color = palette.wallEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, ink * 0.62)
      ..strokeCap = StrokeCap.round;

    // A shadow on the floor, because it is above the floor rather than on it.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cell.center.dx, cell.bottom - c * 0.1),
        width: c * 0.34,
        height: c * 0.1,
      ),
      Paint()..color = palette.shadow,
    );

    if (_paintMaterialSprite(
      canvas,
      BoardMaterialSprite.balloon,
      Rect.fromCenter(
        center: centre + Offset(0, c * 0.13),
        width: c * 0.56,
        height: c * 0.82,
      ),
    )) {
      return;
    }

    // The string, and the knot at the bottom of the balloon.
    final body = Rect.fromCenter(
      center: centre,
      width: c * 0.5,
      height: c * 0.58,
    );
    canvas.drawPath(
      Path()
        ..moveTo(centre.dx, body.bottom)
        ..quadraticBezierTo(
          centre.dx + c * 0.07,
          body.bottom + c * 0.12,
          cell.center.dx,
          cell.bottom - c * 0.11,
        ),
      Paint()
        ..color = palette.wallEdge
        ..style = PaintingStyle.stroke
        ..strokeWidth = ink * 0.55,
    );

    canvas
      ..drawOval(
        body,
        _paintedFill(body, palette.balloon, light: 0.24, shade: 0.2),
      )
      ..save()
      ..clipPath(Path()..addOval(body))
      ..drawOval(
        Rect.fromCenter(
          center: centre + Offset(0, c * 0.14),
          width: c * 0.5,
          height: c * 0.5,
        ),
        Paint()..color = palette.balloonShade,
      )
      ..restore()
      ..drawOval(body, line)
      ..drawPath(
        Path()
          ..moveTo(centre.dx - c * 0.05, body.bottom)
          ..lineTo(centre.dx, body.bottom + c * 0.05)
          ..lineTo(centre.dx + c * 0.05, body.bottom)
          ..close(),
        Paint()..color = palette.balloon,
      )
      ..drawOval(
        Rect.fromCenter(
          center: centre + Offset(-c * 0.11, -c * 0.13),
          width: c * 0.13,
          height: c * 0.17,
        ),
        Paint()..color = palette.balloonSheen,
      );
  }

  /// The balloon keeps its silhouette for the first beat, then breaks into a
  /// small radial snap. It is tied to the same command transition as the rule
  /// change, so reducing motion or stepping never changes when the cell opens.
  void _paintBalloonBurst(
    Canvas canvas,
    BoardGeometry g,
    GridPosition position,
    double ink,
    double progress,
  ) {
    final t = progress.clamp(0.0, 1.0);
    final ease = Curves.easeOutCubic.transform(t);
    final center =
        g.cellRect(position.x, position.y).center - Offset(0, g.cell * 0.06);
    if (t < 0.42) {
      final scale = 1 - ease * 0.42;
      canvas
        ..save()
        ..translate(center.dx, center.dy)
        ..scale(scale)
        ..translate(-center.dx, -center.dy);
      _paintBalloon(canvas, g, position, ink);
      canvas.restore();
    }

    final snap = math.sin(t * math.pi).clamp(0.0, 1.0);
    final ray = Paint()
      ..color = palette.balloonShade.withValues(alpha: snap * 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, ink * (1 - ease * 0.55))
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4 + 0.18;
      final direction = Offset(math.cos(angle), math.sin(angle));
      final from = center + direction * g.cell * (0.16 + ease * 0.15);
      final to = center + direction * g.cell * (0.24 + ease * 0.42);
      canvas
        ..drawLine(from, to, ray)
        ..drawCircle(
          to,
          math.max(1.0, g.cell * 0.035 * (1 - ease)),
          Paint()..color = palette.balloon.withValues(alpha: snap),
        );
    }
  }

  void _paintWall(
    Canvas canvas,
    BoardGeometry g,
    GridPosition position,
    double ink,
  ) {
    final c = g.cell;
    final rect = g.cellRect(position.x, position.y).deflate(c * 0.06);
    if (_paintMaterialSprite(
      canvas,
      BoardMaterialSprite.wall,
      g.cellRect(position.x, position.y).deflate(c * 0.025),
      contain: false,
    )) {
      return;
    }
    _paintBlock(
      canvas,
      rect,
      c * 0.2,
      c * 0.11,
      ink,
      top: palette.wallTop,
      front: palette.wallFront,
      edge: palette.wallEdge,
    );
    // Mortar courses: the non-colour cue that this is masonry, not a crate.
    final mortar = Paint()
      ..color = palette.wallMortar
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.4, c * 0.035)
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
        Offset(rect.left + c * 0.09, rect.top + c * 0.16),
        Offset(rect.left + c * 0.38, rect.top + c * 0.16),
        mortar,
      )
      ..drawLine(
        Offset(rect.left + c * 0.46, rect.top + c * 0.31),
        Offset(rect.left + c * 0.76, rect.top + c * 0.31),
        mortar,
      );
  }

  /// A raised loading bay: contact shadow, shaded base, bevel, dashed border
  /// and a drop chevron. Colour remains the least of its cues.
  void _paintDock(
    Canvas canvas,
    BoardGeometry g,
    GridPosition position,
    double ink,
  ) {
    final c = g.cell;
    final cellRect = g.cellRect(position.x, position.y);
    final rect = cellRect.deflate(c * 0.1);
    final radius = Radius.circular(c * 0.105);
    final lowerRect = rect.shift(Offset(0, c * 0.052));
    final rrect = RRect.fromRectAndRadius(rect, radius);
    final lowerRrect = RRect.fromRectAndRadius(lowerRect, radius);
    final innerRect = rect.deflate(c * 0.052).shift(Offset(0, -c * 0.006));
    final innerRrect = RRect.fromRectAndRadius(
      innerRect,
      Radius.circular(c * 0.068),
    );
    final rasterRect = cellRect.deflate(c * 0.075);
    final dockSprite = sprites.dock(
      physicalSize: rasterRect.shortestSide * devicePixelRatio,
    );
    final paintsRasterDock = dockSprite != null;
    if (dockSprite != null) {
      canvas
        ..drawOval(
          Rect.fromCenter(
            center: rasterRect.center + Offset(0, c * 0.08),
            width: rasterRect.width * 0.88,
            height: c * 0.13,
          ),
          Paint()..color = palette.shadow.withValues(alpha: 0.66),
        )
        ..drawImageRect(
          dockSprite.image,
          dockSprite.source,
          rasterRect,
          Paint()..filterQuality = FilterQuality.medium,
        );
    }
    if (!paintsRasterDock) {
      final outline = Paint()
        ..color = _shaded(palette.dockEdge, 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, c * 0.025);
      canvas
        ..drawOval(
          Rect.fromCenter(
            center: rect.center + Offset(0, c * 0.095),
            width: rect.width * 0.92,
            height: c * 0.16,
          ),
          Paint()..color = palette.shadow.withValues(alpha: 0.72),
        )
        ..drawRRect(
          lowerRrect,
          _paintedFill(
            lowerRect,
            _shaded(palette.dockEdge, 0.14),
            light: 0.08,
            shade: 0.28,
          ),
        )
        ..drawRRect(
          rrect,
          _paintedFill(rect, palette.dockFill, light: 0.32, shade: 0.18),
        )
        ..drawRRect(rrect, outline)
        ..drawRRect(
          innerRrect,
          _paintedFill(innerRect, palette.dockFill, light: 0.24, shade: 0.12),
        )
        ..drawRRect(
          innerRrect,
          Paint()
            ..color = _shaded(palette.dockEdge, 0.08).withValues(alpha: 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.0, c * 0.022),
        )
        ..drawLine(
          rect.topLeft + Offset(c * 0.12, c * 0.035),
          rect.topRight + Offset(-c * 0.12, c * 0.035),
          Paint()
            ..color = _lit(palette.dockFill, 0.42).withValues(alpha: 0.75)
            ..strokeWidth = math.max(0.9, c * 0.021)
            ..strokeCap = StrokeCap.round,
        )
        ..drawLine(
          innerRect.bottomLeft + Offset(c * 0.08, c * 0.008),
          innerRect.bottomRight + Offset(-c * 0.08, c * 0.008),
          Paint()
            ..color = _shaded(palette.dockFill, 0.3).withValues(alpha: 0.48)
            ..strokeWidth = math.max(0.8, c * 0.018)
            ..strokeCap = StrokeCap.round,
        );

      final border = Paint()
        ..color = palette.dockEdge
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, c * 0.032);
      canvas.drawPath(
        _dashed(
          Path()..addRRect(
            RRect.fromRectAndRadius(
              rect.deflate(c * 0.022),
              Radius.circular(c * 0.086),
            ),
          ),
          c * 0.105,
          c * 0.08,
        ),
        border,
      );
    }

    var center = innerRect.center;
    if (frame.delivered) {
      // The robot parks on the dock when it drops the parcel, so the delivered
      // crate is shifted clear of the chassis.
      final onDock =
          (frame.pose.x - position.x).abs() < 0.5 &&
          (frame.pose.y - position.y).abs() < 0.5;
      final target = onDock
          ? center + _peekOffset(g, frame.level, position)
          : center;
      // Gone once something has collected it.
      if (frame.deliveredExit >= 1) {
        // Nothing here but the dock and its tick.
      } else if (frame.delivery > 0) {
        const handoff = 0.55;
        final drop = ((frame.delivery - handoff) / (1 - handoff)).clamp(
          0.0,
          1.0,
        );
        final ease = Curves.easeOutCubic.transform(drop);
        final carried =
            g.center(frame.pose.x, frame.pose.y) +
            carriedParcelWorldOffset(c, frame.pose.angle);
        final lift = Offset(0, -math.sin(drop * math.pi) * c * 0.14);
        final settle = math.sin(drop * math.pi * 2) * (1 - drop) * 0.05;
        // Match the .58-cell cargo-deck source at the hand-off, then let the
        // crate return to its full floor size as it lands.
        final startScale = onDock ? 0.78 : 0.71;
        _paintParcel(
          canvas,
          Offset.lerp(carried, target, ease)! + lift,
          c * (onDock ? 0.74 : 0.82),
          ink,
          scale: startScale + ease * (1 - startScale) + settle,
        );
      } else if (frame.deliveredExit <= 0) {
        _paintParcel(canvas, target, c * (onDock ? 0.74 : 0.82), ink, scale: 1);
      } else {
        // Lifted rather than slid: the collector is not drawn, so a direction
        // would be a claim about something the player cannot see.
        final t = frame.deliveredExit;
        canvas.saveLayer(
          rect.inflate(c * 0.5),
          Paint()..color = Color.fromRGBO(0, 0, 0, 1 - t),
        );
        _paintParcel(
          canvas,
          target + Offset(0, -c * 0.14 * t),
          c * (onDock ? 0.74 : 0.82),
          ink,
          scale: 1 - t * 0.14,
        );
        canvas.restore();
      }
    } else if (!paintsRasterDock) {
      final chevron = Paint()
        ..color = palette.dockMark
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.8, c * 0.055)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      for (var i = 0; i < 2; i++) {
        final dy = center.dy + c * (i * 0.15 - 0.11);
        canvas.drawPath(
          Path()
            ..moveTo(center.dx - c * 0.14, dy)
            ..lineTo(center.dx, dy + c * 0.11)
            ..lineTo(center.dx + c * 0.14, dy),
          chevron,
        );
      }
    }

    // The selected raster owns its two upper rubber stops, dark threshold and
    // side guides. They remain visible around a robot parked in the centre;
    // the fallback keeps the older dashed border and procedural chevron.

    if (frame.delivery > 0) {
      final t = Curves.easeOutCubic.transform(frame.delivery.clamp(0.0, 1.0));
      canvas.drawCircle(
        center,
        c * (0.3 + t * 0.55),
        Paint()
          ..color = palette.success.withValues(alpha: (1 - t) * 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, c * 0.05 * (1 - t)),
      );
    }
  }

  /// The route already executed.
  ///
  /// A run leaves an artefact: after the program stops, the line and its origin
  /// ring still say where the robot went. The line is drawn over a casing in
  /// the floor colour so it cuts cleanly across tiles and its own crossings.
  void _paintTrail(Canvas canvas, BoardGeometry g) {
    if (frame.trail.isEmpty) {
      return;
    }
    final origin = g.center(frame.trail.first.x, frame.trail.first.y);

    if (frame.trail.length > 1) {
      final path = Path()..moveTo(origin.dx, origin.dy);
      for (final position in frame.trail.skip(1)) {
        final point = g.center(position.x, position.y);
        path.lineTo(point.dx, point.dy);
      }
      canvas
        ..drawPath(
          path,
          Paint()
            ..color = palette.plate
            ..style = PaintingStyle.stroke
            ..strokeWidth = g.cell * 0.15
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        )
        ..drawPath(
          path,
          Paint()
            ..color = palette.trail
            ..style = PaintingStyle.stroke
            ..strokeWidth = g.cell * 0.075
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
    }

    canvas
      ..drawCircle(origin, g.cell * 0.1, Paint()..color = palette.plate)
      ..drawCircle(
        origin,
        g.cell * 0.1,
        Paint()
          ..color = palette.trail
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.4, g.cell * 0.04),
      );
  }

  /// A taped crate. The tape cross is the shape cue that identifies the parcel.
  void _paintParcel(
    Canvas canvas,
    Offset center,
    double cell,
    double ink, {
    required double scale,
    bool castsShadow = true,
  }) {
    if (scale <= 0.02) {
      return;
    }
    final rasterSide = cell * 0.6 * scale;
    if (_paintMaterialSprite(
      canvas,
      BoardMaterialSprite.parcel,
      Rect.fromCenter(center: center, width: rasterSide, height: rasterSide),
      castsShadow: castsShadow,
    )) {
      return;
    }
    final side = cell * 0.52 * scale;
    final relief = side * 0.34;
    final rect = Rect.fromCenter(
      center: center,
      width: side,
      height: side + relief * 0.5,
    );
    _paintBlock(
      canvas,
      rect,
      relief,
      side * 0.16,
      ink * scale,
      top: palette.parcel,
      front: palette.parcelEdge,
      edge: palette.wallEdge,
      castsShadow: castsShadow,
    );
    final top = Rect.fromLTWH(
      rect.left,
      rect.top,
      rect.width,
      rect.height - relief,
    );

    // Corrugation and flap seams are deliberately sparse. They make the top
    // read as cardboard at tablet and desktop scale but disappear before they
    // can muddy the tape cross on a small phone board.
    if (side >= 20) {
      final fibre = Paint()
        ..color = _shaded(palette.parcel, 0.2).withValues(alpha: 0.34)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.65, side * 0.014)
        ..strokeCap = StrokeCap.round;
      canvas
        ..drawLine(
          Offset(top.left + side * 0.08, top.top + side * 0.23),
          Offset(top.left + side * 0.25, top.top + side * 0.19),
          fibre,
        )
        ..drawLine(
          Offset(top.right - side * 0.24, top.top + side * 0.13),
          Offset(top.right - side * 0.08, top.top + side * 0.17),
          fibre,
        )
        ..drawLine(
          Offset(top.left + side * 0.05, top.bottom - side * 0.17),
          Offset(top.left + side * 0.19, top.bottom - side * 0.14),
          fibre,
        );

      final flap = Paint()
        ..color = palette.parcelEdge.withValues(alpha: 0.33)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.7, side * 0.018)
        ..strokeCap = StrokeCap.round;
      canvas
        ..drawLine(
          top.topLeft + Offset(side * 0.06, side * 0.06),
          top.center - Offset(side * 0.09, 0),
          flap,
        )
        ..drawLine(
          top.topRight + Offset(-side * 0.06, side * 0.06),
          top.center + Offset(side * 0.09, 0),
          flap,
        );
    }

    final tape = Paint()
      ..color = palette.parcelTape
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, side * 0.13);
    canvas
      ..drawLine(
        Offset(top.left, top.center.dy),
        Offset(top.right, top.center.dy),
        tape,
      )
      ..drawLine(
        Offset(top.center.dx, top.top),
        Offset(top.center.dx, rect.bottom),
        tape,
      );

    // The blank shipping label is intentionally text-free. It is supporting
    // texture, never the parcel's identity, so omit it below a useful size.
    if (side >= 32) {
      final labelRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          top.right - side * 0.24,
          top.bottom - side * 0.18,
          side * 0.16,
          side * 0.1,
        ),
        Radius.circular(side * 0.025),
      );
      canvas
        ..drawRRect(labelRect, Paint()..color = _lit(palette.parcelTape, 0.22))
        ..drawRRect(
          labelRect,
          Paint()
            ..color = palette.parcelEdge.withValues(alpha: 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(0.7, side * 0.014),
        );
    }
  }

  /// Cargo sits on the rear service deck, leaving the forward eyes and bumper
  /// readable in every direction. This offset is in robot-local coordinates.
  @visibleForTesting
  static Offset carriedParcelOffset(double cell) => Offset(0, cell * 0.17);

  @visibleForTesting
  static Offset carriedParcelWorldOffset(double cell, double angle) {
    final local = carriedParcelOffset(cell);
    final cosine = math.cos(angle);
    final sine = math.sin(angle);
    return Offset(
      local.dx * cosine - local.dy * sine,
      local.dx * sine + local.dy * cosine,
    );
  }

  /// Signed belt travel for one tread. Straight motion advances both belts;
  /// an in-place turn drives them in opposite directions.
  @visibleForTesting
  static double treadTravel({
    required double motion,
    required double side,
    required bool moving,
    required bool turning,
    required double turnDirection,
  }) {
    final progress = motion.clamp(0.0, 1.0);
    if (moving) return progress;
    if (!turning) return 0;
    final direction = turnDirection.abs() < 0.001 ? 1.0 : turnDirection.sign;
    return progress * side.sign * direction;
  }

  void _paintRobotTrack(
    Canvas canvas,
    double cell,
    double ink,
    double side,
    double travel,
  ) {
    final centerX = side * cell * 0.32;
    final outer = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(centerX, cell * 0.01),
        width: cell * 0.17,
        height: cell * 0.56,
      ),
      Radius.circular(cell * 0.024),
    );
    final well = outer.deflate(math.max(0.8, cell * 0.016));
    final belt = well.deflate(math.max(0.65, cell * 0.009));
    final outline = Paint()
      ..color = palette.robotEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = ink;

    canvas
      ..drawRRect(
        outer.shift(Offset(cell * 0.008, cell * 0.025)),
        Paint()..color = palette.shadow,
      )
      ..drawRRect(
        outer,
        _paintedFill(
          outer.outerRect,
          _shaded(palette.robotTread, 0.24),
          light: 0.14,
          shade: 0.32,
        ),
      )
      // A dark continuous reveal around the rubber is the tread's inner
      // shadow. Keeping it as one quiet shape gives the belt depth without
      // the row of wheel circles reading as loose stones.
      ..drawRRect(well, Paint()..color = _shaded(palette.robotTread, 0.68))
      ..drawRRect(
        belt,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: <Color>[
              _shaded(palette.robotTread, 0.42),
              _shaded(palette.robotTread, 0.18),
              _shaded(palette.robotTread, 0.42),
            ],
            stops: const <double>[0, 0.5, 1],
          ).createShader(belt.outerRect),
      )
      ..drawRRect(outer, outline);

    // Five broad monochrome bars span the full visible belt. They advance by
    // one spacing per move (and in opposite directions during a turn). Extra
    // wrapped copies are clipped at the track's shallow-cornered ends, making
    // the loop continuous without adding a second kind of mark.
    const barCount = 5;
    final step = belt.height / barCount;
    final wrappedTravel = ((travel % 1) + 1) % 1;
    final phase = wrappedTravel * step;
    final barHeight = math.max(1.8, cell * 0.036);
    final barFill = Paint()..color = _lit(palette.robotTread, 0.12);
    canvas
      ..save()
      ..clipRRect(belt);
    for (var i = -1; i <= barCount; i++) {
      final lug = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(centerX, belt.top + (i + 0.5) * step + phase),
          width: belt.width * 0.96,
          height: barHeight,
        ),
        Radius.circular(barHeight * 0.1),
      );
      canvas.drawRRect(lug, barFill);
    }
    canvas
      ..restore()
      // One restrained rim catch preserves the board's upper-left light. It
      // belongs to the housing, not to the five monochrome tread bars.
      ..drawArc(
        well.outerRect,
        math.pi * 0.98,
        math.pi * 0.45,
        false,
        Paint()
          ..color = _lit(palette.robotTread, 0.46).withValues(alpha: 0.42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.55, ink * 0.2)
          ..strokeCap = StrokeCap.round,
      );
  }

  void _paintRasterTreadBars(
    Canvas canvas,
    double cell,
    double side,
    double travel,
  ) => paintTreadBars(canvas, cell, side, travel, palette);

  /// The five crossbars on one tread belt, drawn where the sheet leaves a
  /// recessed rubber band.
  ///
  /// Public because the icon is the same robot: `tool/make_icons.dart` draws
  /// the sheet and then calls this, so an icon cannot quietly become a
  /// different machine from the one on the board (D-030 keeps anything that
  /// moves in the painter, and these move).
  static void paintTreadBars(
    Canvas canvas,
    double cell,
    double side,
    double travel,
    BoardPalette palette,
  ) {
    // The raster supplies one long rectangular recessed rubber belt. These
    // five animated crossbars span its full width and its full visible length;
    // they are raised treads, never vent slots or a plastic grille.
    final belt = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(side * cell * 0.32, -cell * 0.02),
        width: cell * 0.14,
        height: cell * 0.51,
      ),
      Radius.circular(cell * 0.012),
    );
    const barCount = 5;
    final step = belt.height / barCount;
    final phase = (((travel % 1) + 1) % 1) * step;
    final barHeight = math.max(1.15, cell * 0.026);
    final barFill = Paint()..color = _lit(palette.robotTread, 0.17);
    canvas
      ..save()
      ..clipRRect(belt);
    for (var index = -1; index <= barCount; index++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(
              belt.center.dx,
              belt.top + (index + 0.5) * step + phase,
            ),
            width: belt.width * 0.9,
            height: barHeight,
          ),
          Radius.circular(barHeight * 0.16),
        ),
        barFill,
      );
    }
    canvas.restore();
  }

  bool get _collisionDamageVisible =>
      frame.crash != null && (!frame.collisionAnimating || frame.bump >= 0.32);

  bool _paintRasterRobot(
    Canvas canvas,
    Offset center,
    double cell,
    double ink,
    RobotPose pose,
  ) {
    final physicalWidth = cell * 0.82 * devicePixelRatio;
    final normal = sprites.robot(physicalWidth: physicalWidth);
    final sprite = _collisionDamageVisible
        ? sprites.damagedRobot(physicalWidth: physicalWidth) ?? normal
        : normal;
    if (sprite == null) return false;
    final width = cell * 0.82;
    final target = Rect.fromCenter(
      center: Offset.zero,
      width: width,
      height: width * sprite.source.height / sprite.source.width,
    );
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..drawOval(
        Rect.fromCenter(
          center: Offset(cell * 0.018, cell * 0.31),
          width: cell * 0.8,
          height: cell * 0.15,
        ),
        Paint()..color = palette.shadow,
      )
      // Body, face, bumper, antenna, deck and tread housings share this one
      // transform. Nothing visible on the robot stays square to the screen.
      ..rotate(pose.angle)
      ..drawImageRect(
        sprite.image,
        sprite.source,
        target,
        Paint()..filterQuality = FilterQuality.medium,
      );

    for (final side in <double>[-1, 1]) {
      _paintRasterTreadBars(
        canvas,
        cell,
        side,
        treadTravel(
          motion: frame.motion,
          side: side,
          moving: frame.moving,
          turning: frame.turning,
          turnDirection: frame.turnDirection,
        ),
      );
    }

    if (pose.carrying) {
      _paintParcel(
        canvas,
        carriedParcelOffset(cell),
        cell * 0.58,
        ink,
        scale: 1,
        castsShadow: false,
      );
      final rail = Paint()
        ..color = _lit(palette.robotTread, 0.36)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.9, ink * 0.42)
        ..strokeCap = StrokeCap.round;
      for (final side in <double>[-1, 1]) {
        final x = side * cell * 0.17;
        canvas.drawLine(
          Offset(x, carriedParcelOffset(cell).dy - cell * 0.1),
          Offset(x, carriedParcelOffset(cell).dy + cell * 0.1),
          rail,
        );
      }
    }
    canvas.restore();
    return true;
  }

  /// A courier trolley with a face.
  ///
  /// Every visible component turns in one robot-local coordinate system.
  /// Facing survives greyscale three ways: the crescent bumper, the running
  /// gear behind it, and the eyes fixed at the front.
  void _paintRobot(Canvas canvas, BoardGeometry g, double ink) {
    final pose = frame.pose;
    final c = g.cell;
    var center = g.center(pose.x, pose.y);
    if (frame.bump > 0) {
      // Lean into the obstacle and recoil: a short there-and-back nudge.
      final t = math.sin(frame.bump.clamp(0.0, 1.0) * math.pi);
      // Compress only as far as the front bumper. A deeper lunge lets the
      // contact burst cover an eye and makes the chassis appear to enter the
      // wall instead of rebounding from it.
      center += pose.facing * (c * 0.075 * t);
    }
    if (frame.moving) {
      // Two soft wheel beats per cell. The pose still lands exactly on the
      // simulator coordinate; this is only a few pixels of character acting.
      final hop = math.sin(frame.motion * math.pi * 2).abs() * c * 0.026;
      center += Offset(0, -hop);
      final accent = math.sin(frame.motion * math.pi).clamp(0.0, 1.0);
      final behind = -pose.facing;
      final side = Offset(-behind.dy, behind.dx);
      final speedLine = Paint()
        ..color = palette.trail.withValues(alpha: accent * 0.62)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, ink * 0.48)
        ..strokeCap = StrokeCap.round;
      for (final offset in <double>[-0.13, 0.13]) {
        final from = center + behind * c * 0.34 + side * c * offset;
        canvas.drawLine(from, from + behind * c * 0.16, speedLine);
      }
    }
    if (_paintRasterRobot(canvas, center, c, ink, pose)) {
      return;
    }

    final line = Paint()
      ..color = palette.robotEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = ink
      ..strokeJoin = StrokeJoin.round;
    final robotTop = _collisionDamageVisible
        ? Color.lerp(palette.robotTop, palette.cell, 0.28)!
        : palette.robotTop;
    final robotFront = _collisionDamageVisible
        ? Color.lerp(palette.robotFront, palette.cell, 0.24)!
        : palette.robotFront;

    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..drawOval(
        Rect.fromCenter(
          center: Offset(c * 0.018, c * 0.31),
          width: c * 0.8,
          height: c * 0.15,
        ),
        Paint()..color = palette.shadow,
      )
      ..rotate(pose.angle);

    // Treads sit wider than the chassis so they read as running gear rather
    // than as an outline. The outer transform turns every robot component.
    for (final side in <double>[-1, 1]) {
      _paintRobotTrack(
        canvas,
        c,
        ink,
        side,
        treadTravel(
          motion: frame.motion,
          side: side,
          moving: frame.moving,
          turning: frame.turning,
          turnDirection: frame.turnDirection,
        ),
      );
    }

    // One silhouette with a shaded band clipped inside it: two stroked shapes
    // would double the ink line into a dark ring and lose the volume.
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(0, -c * 0.01),
        width: c * 0.58,
        height: c * 0.62,
      ),
      Radius.circular(c * 0.16),
    );
    canvas
      ..drawRRect(body, _paintedFill(body.outerRect, robotTop, light: 0.28))
      ..save()
      ..clipRRect(body)
      ..drawRect(
        Rect.fromLTRB(
          body.left,
          body.bottom - c * 0.17,
          body.right,
          body.bottom,
        ),
        _paintedFill(
          Rect.fromLTRB(
            body.left,
            body.bottom - c * 0.17,
            body.right,
            body.bottom,
          ),
          robotFront,
          light: 0.08,
          shade: 0.2,
        ),
      )
      ..restore()
      ..drawRRect(body, line)
      ..drawLine(
        Offset(body.left + c * 0.13, body.top + ink * 0.7),
        Offset(body.right - c * 0.13, body.top + ink * 0.7),
        Paint()
          ..color = _lit(palette.robotTop, 0.45).withValues(alpha: 0.8)
          ..strokeWidth = math.max(0.9, ink * 0.42)
          ..strokeCap = StrokeCap.round,
      );

    if (_collisionDamageVisible) {
      final concreteDust = Color.lerp(
        palette.cell,
        palette.wallMortar,
        0.22,
      )!.withValues(alpha: 0.3);
      final dust = Paint()..color = concreteDust;
      canvas
        ..save()
        ..clipRRect(body)
        ..drawOval(
          Rect.fromCenter(
            center: Offset(-c * 0.15, -c * 0.22),
            width: c * 0.13,
            height: c * 0.05,
          ),
          dust,
        )
        ..drawOval(
          Rect.fromCenter(
            center: Offset(c * 0.045, -c * 0.2),
            width: c * 0.1,
            height: c * 0.04,
          ),
          dust,
        )
        ..drawOval(
          Rect.fromCenter(
            center: Offset(c * 0.19, -c * 0.055),
            width: c * 0.075,
            height: c * 0.034,
          ),
          dust,
        )
        ..drawOval(
          Rect.fromCenter(
            center: Offset(-c * 0.16, c * 0.065),
            width: c * 0.06,
            height: c * 0.028,
          ),
          dust,
        )
        ..restore();
    }

    // A few directional edge marks keep the painted-metal body related to the
    // accepted hand-drawn reference. They follow the silhouette and never
    // become a uniform scratch texture.
    final bodyWear = Paint()
      ..color = _lit(robotTop, 0.55).withValues(alpha: 0.62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.7, ink * 0.28)
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
        Offset(body.left + c * 0.055, body.top + c * 0.075),
        Offset(body.left + c * 0.105, body.top + c * 0.045),
        bodyWear,
      )
      ..drawLine(
        Offset(body.right - c * 0.035, body.top + c * 0.13),
        Offset(body.right - c * 0.035, body.top + c * 0.19),
        bodyWear,
      )
      ..drawLine(
        Offset(body.left + c * 0.04, body.bottom - c * 0.105),
        Offset(body.left + c * 0.075, body.bottom - c * 0.085),
        bodyWear,
      );

    // A recessed service/cargo deck gives the top-down chassis a useful
    // structure instead of a single blue lozenge. It stays visible when empty
    // and becomes the physical seat for the carried parcel.
    final deck = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: carriedParcelOffset(c),
        width: c * 0.36,
        height: c * 0.26,
      ),
      Radius.circular(c * 0.065),
    );
    canvas
      ..drawRRect(
        deck,
        _paintedFill(
          deck.outerRect,
          _shaded(robotTop, 0.1),
          light: 0.16,
          shade: 0.2,
        ),
      )
      ..drawRRect(
        deck,
        Paint()
          ..color = palette.robotEdge.withValues(alpha: 0.82)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.9, ink * 0.5),
      );
    for (final dx in <double>[-0.13, 0.13]) {
      for (final dy in <double>[-0.08, 0.08]) {
        final screw = Offset(dx * c, carriedParcelOffset(c).dy + dy * c);
        canvas
          ..drawCircle(screw, c * 0.018, Paint()..color = palette.robotEdge)
          ..drawCircle(
            screw - Offset(c * 0.004, c * 0.005),
            c * 0.006,
            Paint()..color = _lit(palette.robotTread, 0.52),
          );
      }
    }

    // The crate is carried on the service deck, not over the face. The bumper
    // now runs around the outside of the chassis and never sweeps through it.
    if (pose.carrying) {
      canvas.drawOval(
        Rect.fromCenter(
          center: carriedParcelOffset(c) + Offset(c * 0.012, c * 0.07),
          width: c * 0.31,
          height: c * 0.1,
        ),
        Paint()..color = palette.shadow,
      );
      _paintParcel(
        canvas,
        carriedParcelOffset(c),
        c * 0.58,
        ink,
        scale: 1,
        castsShadow: false,
      );

      // Two retaining rails sit above the parcel edges, making the load look
      // attached to the machine rather than pasted over its roof.
      final rail = Paint()
        ..color = _lit(palette.robotTread, 0.36)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.9, ink * 0.42)
        ..strokeCap = StrokeCap.round;
      for (final side in <double>[-1, 1]) {
        final x = side * c * 0.17;
        canvas.drawLine(
          Offset(x, carriedParcelOffset(c).dy - c * 0.1),
          Offset(x, carriedParcelOffset(c).dy + c * 0.1),
          rail,
        );
      }
    }

    // The antenna is on the rear of the same rotating chassis.
    final antennaSpring = frame.moving || frame.turning
        ? math.sin(frame.motion * math.pi) * c * (frame.turning ? 0.075 : 0.045)
        : 0.0;
    final antennaRoot = Offset(c * 0.16, c * 0.24);
    final antennaTip = Offset(c * 0.27 - antennaSpring, c * 0.44);
    final antennaStem = antennaTip - antennaRoot;
    final antennaNormal =
        Offset(-antennaStem.dy, antennaStem.dx) / antennaStem.distance;
    canvas
      ..drawLine(
        antennaRoot,
        antennaTip,
        Paint()
          ..color = palette.robotEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = ink * 0.8
          ..strokeCap = StrokeCap.round,
      )
      ..drawCircle(
        antennaRoot,
        c * 0.034,
        Paint()..color = _lit(palette.robotTread, 0.32),
      )
      ..drawCircle(
        antennaRoot,
        c * 0.034,
        Paint()
          ..color = palette.robotEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.8, ink * 0.4),
      );
    final spring = Paint()
      ..color = _lit(palette.robotTread, 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.65, ink * 0.25)
      ..strokeCap = StrokeCap.round;
    for (final t in <double>[0.28, 0.46, 0.64]) {
      final ring = antennaRoot + antennaStem * t;
      canvas.drawLine(
        ring - antennaNormal * c * 0.018,
        ring + antennaNormal * c * 0.018,
        spring,
      );
    }
    canvas
      ..drawCircle(antennaTip, c * 0.055, Paint()..color = palette.robotBumper)
      ..drawCircle(antennaTip, c * 0.055, line)
      ..drawCircle(
        antennaTip - Offset(c * 0.017, c * 0.019),
        c * 0.013,
        Paint()
          ..color = _lit(palette.robotBumper, 0.62)
          ..blendMode = BlendMode.srcOver,
      );

    // The normal shallow crescent marks the front. After a collision it
    // straightens into a short bar, so the settled machine no longer smiles.
    canvas.save();
    final bumper = Path();
    if (_collisionDamageVisible) {
      bumper.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(0, -c * 0.382),
            width: c * 0.4,
            height: c * 0.046,
          ),
          Radius.circular(c * 0.007),
        ),
      );
    } else {
      bumper
        ..moveTo(-c * 0.22, -c * 0.375)
        ..cubicTo(
          -c * 0.12,
          -c * 0.425,
          c * 0.12,
          -c * 0.425,
          c * 0.22,
          -c * 0.375,
        )
        ..cubicTo(
          c * 0.115,
          -c * 0.345,
          -c * 0.115,
          -c * 0.345,
          -c * 0.22,
          -c * 0.375,
        )
        ..close();
    }
    final bumperShadow = bumper.shift(Offset(c * 0.008, c * 0.025));
    final bumperHighlight = _collisionDamageVisible
        ? (Path()
            ..moveTo(-c * 0.12, -c * 0.391)
            ..lineTo(c * 0.12, -c * 0.391))
        : (Path()
            ..moveTo(-c * 0.13, -c * 0.39)
            ..quadraticBezierTo(0, -c * 0.414, c * 0.13, -c * 0.39));
    final mount = Paint()
      ..color = palette.robotEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, ink * 0.62)
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
        Offset(-c * 0.13, -c * 0.24),
        Offset(-c * 0.13, -c * 0.35),
        mount,
      )
      ..drawLine(
        Offset(c * 0.13, -c * 0.24),
        Offset(c * 0.13, -c * 0.35),
        mount,
      )
      ..drawPath(
        bumperShadow,
        Paint()..color = _shaded(palette.robotBumper, 0.38),
      )
      ..drawPath(
        bumper,
        _paintedFill(
          bumper.getBounds(),
          palette.robotBumper,
          light: 0.26,
          shade: 0.18,
        ),
      )
      ..drawPath(bumper, line)
      ..drawPath(
        bumperHighlight,
        Paint()
          ..color = _lit(palette.robotBumper, 0.5).withValues(alpha: 0.78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.75, ink * 0.32)
          ..strokeCap = StrokeCap.round,
      )
      ..restore();

    if (_collisionDamageVisible) {
      canvas.drawPath(
        Path()
          ..moveTo(-c * 0.075, -c * 0.31)
          ..lineTo(0, -c * 0.275)
          ..lineTo(c * 0.065, -c * 0.315),
        Paint()
          ..color = palette.robotEdge.withValues(alpha: 0.34)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.75, ink * 0.28)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Eyes and pupils use robot-local north: the enclosing transform rotates
    // that gaze with the chassis, so they are always physically at the front.
    const gaze = Offset(0, -1);
    final eyeCentre = Offset(0, -c * 0.14) + gaze * (c * 0.015);
    final eyeHeight = c * (0.18 - math.sin(frame.bump * math.pi) * 0.035);
    for (final side in <double>[-1, 1]) {
      final eye = eyeCentre + Offset(side * c * 0.115, 0);
      canvas
        ..drawOval(
          Rect.fromCenter(center: eye, width: c * 0.15, height: eyeHeight),
          Paint()..color = palette.robotEye,
        )
        ..drawOval(
          Rect.fromCenter(center: eye, width: c * 0.15, height: eyeHeight),
          Paint()
            ..color = palette.robotEdge
            ..style = PaintingStyle.stroke
            ..strokeWidth = ink * 0.75,
        )
        ..drawCircle(
          eye + gaze * (c * 0.032),
          c * 0.036,
          Paint()..color = palette.robotEdge,
        )
        ..drawCircle(
          eye + gaze * (c * 0.032) - Offset(c * 0.012, c * 0.014),
          c * 0.009,
          Paint()..color = palette.robotEye.withValues(alpha: 0.9),
        );
    }

    canvas.restore();
  }

  /// A blocked move is marked at the physical contact point, not by painting a
  /// red bar over the wall or board edge. The irregular burst remains after
  /// the impact; concrete fragments exist only during the collision beat.
  @visibleForTesting
  static Offset collisionImpactPoint(BoardGeometry geometry, BoardCrash crash) {
    final facing = Offset(
      (crash.into.x - crash.from.x).toDouble(),
      (crash.into.y - crash.from.y).toDouble(),
    );
    return geometry.center(crash.from.x, crash.from.y) +
        facing * geometry.cell * 0.42;
  }

  void _paintCollisionEffect(
    Canvas canvas,
    BoardGeometry g,
    BoardCrash crash,
    double ink,
  ) {
    final c = g.cell;
    final facing = Offset(
      (crash.into.x - crash.from.x).toDouble(),
      (crash.into.y - crash.from.y).toDouble(),
    );
    final sideways = Offset(-facing.dy, facing.dx);
    final impact = collisionImpactPoint(g, crash);
    final progress = frame.bump.clamp(0.0, 1.0);
    final appear = frame.collisionAnimating
        ? ((progress - 0.04) / 0.22).clamp(0.0, 1.0)
        : 1.0;
    final settle = frame.collisionAnimating
        ? ((progress - 0.44) / 0.56).clamp(0.0, 1.0)
        : 1.0;
    final scale = 0.42 + appear * 0.72 - settle * 0.16;
    final radius = c * 0.125 * scale;
    final crashAngle = math.atan2(facing.dx, -facing.dy);
    final rotation = crashAngle + progress * 0.18;
    final star = _impactStar(impact, radius, rotation);
    final innerStar = _impactStar(
      impact - facing * c * 0.005,
      radius * 0.54,
      rotation + 0.19,
    );
    final starAlpha = appear.toDouble();
    canvas
      ..drawPath(
        star.shift(Offset(c * 0.012, c * 0.018)),
        Paint()..color = palette.shadow.withValues(alpha: 0.62 * starAlpha),
      )
      ..drawPath(
        star,
        Paint()
          ..color = _lit(palette.parcelTape, 0.34).withValues(alpha: starAlpha),
      )
      ..drawPath(
        innerStar,
        Paint()..color = palette.blocked.withValues(alpha: 0.82 * starAlpha),
      )
      ..drawPath(
        star,
        Paint()
          ..color = palette.robotEdge.withValues(alpha: starAlpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.0, ink * 0.52)
          ..strokeJoin = StrokeJoin.round,
      );

    if (!frame.collisionAnimating ||
        !frame.level.walls.contains(crash.into) ||
        progress <= 0.08 ||
        progress >= 1) {
      return;
    }

    final scatter = Curves.easeOutCubic.transform(
      ((progress - 0.08) / 0.92).clamp(0.0, 1.0),
    );
    // Pieces travel fast but keep their body until the last part of the beat;
    // a linear fade made all but the nearest chip disappear at phone scale.
    final fade = (1 - scatter * scatter).clamp(0.0, 1.0);
    const fragments =
        <
          ({
            double forward,
            double lateral,
            double distance,
            double size,
            double spin,
          })
        >[
          (
            forward: -0.72,
            lateral: -1.3,
            distance: 0.78,
            size: 0.052,
            spin: -2.4,
          ),
          (
            forward: -0.22,
            lateral: -1.45,
            distance: 0.72,
            size: 0.042,
            spin: 3.1,
          ),
          (
            forward: 0.24,
            lateral: -1.08,
            distance: 0.68,
            size: 0.047,
            spin: -3.6,
          ),
          (
            forward: -1.25,
            lateral: -0.68,
            distance: 0.8,
            size: 0.038,
            spin: 2.7,
          ),
          (
            forward: -1.36,
            lateral: 0.05,
            distance: 0.7,
            size: 0.05,
            spin: -2.9,
          ),
          (
            forward: -1.08,
            lateral: 0.78,
            distance: 0.8,
            size: 0.041,
            spin: 3.8,
          ),
          (
            forward: -0.28,
            lateral: 1.36,
            distance: 0.72,
            size: 0.048,
            spin: -3.2,
          ),
          (
            forward: 0.18,
            lateral: 1.04,
            distance: 0.66,
            size: 0.044,
            spin: 2.3,
          ),
        ];
    final rubble = <Color>[
      _lit(palette.wallMortar, 0.38),
      _lit(palette.wallTop, 0.2),
      _shaded(palette.wallMortar, 0.06),
    ];
    for (var index = 0; index < fragments.length; index++) {
      final fragment = fragments[index];
      final direction = facing * fragment.forward + sideways * fragment.lateral;
      final center =
          impact +
          facing * c * 0.035 +
          direction * (c * fragment.distance * scatter);
      final size = c * fragment.size * (1 - scatter * 0.22);
      final angle = fragment.spin * scatter + index * 0.73;
      final shard = Path()
        ..moveTo(
          center.dx + math.cos(angle) * size,
          center.dy + math.sin(angle) * size,
        )
        ..lineTo(
          center.dx + math.cos(angle + 2.05) * size * 0.82,
          center.dy + math.sin(angle + 2.05) * size * 0.82,
        )
        ..lineTo(
          center.dx + math.cos(angle + 3.65) * size * 0.64,
          center.dy + math.sin(angle + 3.65) * size * 0.64,
        )
        ..close();
      canvas
        ..drawPath(
          shard.shift(Offset(c * 0.008, c * 0.012)),
          Paint()..color = palette.shadow.withValues(alpha: 0.4 * fade),
        )
        ..drawPath(
          shard,
          Paint()
            ..color = rubble[index % rubble.length].withValues(alpha: fade),
        )
        ..drawPath(
          shard,
          Paint()
            ..color = palette.wallEdge.withValues(alpha: 0.82 * fade)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(0.45, ink * 0.16)
            ..strokeJoin = StrokeJoin.round,
        );
    }
  }

  static Path _impactStar(Offset center, double radius, double rotation) {
    const outer = <double>[
      1,
      0.78,
      1.08,
      0.86,
      0.96,
      0.75,
      1.04,
      0.82,
      1.1,
      0.8,
      0.93,
      0.74,
    ];
    const inner = <double>[
      0.36,
      0.43,
      0.31,
      0.39,
      0.34,
      0.45,
      0.32,
      0.4,
      0.35,
      0.42,
      0.3,
      0.38,
    ];
    final path = Path();
    for (var ray = 0; ray < outer.length; ray++) {
      final outerAngle = rotation + ray * math.pi * 2 / outer.length;
      final innerAngle = outerAngle + math.pi / outer.length;
      final tip =
          center +
          Offset(math.cos(outerAngle), math.sin(outerAngle)) *
              radius *
              outer[ray];
      final valley =
          center +
          Offset(math.cos(innerAngle), math.sin(innerAngle)) *
              radius *
              inner[ray];
      if (ray == 0) {
        path.moveTo(tip.dx, tip.dy);
      } else {
        path.lineTo(tip.dx, tip.dy);
      }
      path.lineTo(valley.dx, valley.dy);
    }
    return path..close();
  }

  /// Confirms a delivery even when the robot is parked on top of the dock.
  void _paintDeliveredBadge(
    Canvas canvas,
    BoardGeometry g,
    GridPosition position,
    double ink,
  ) {
    final rect = g.cellRect(position.x, position.y);
    final center = Offset(rect.right - g.cell * 0.2, rect.top + g.cell * 0.2);
    final radius = g.cell * 0.16;
    canvas
      ..drawCircle(center, radius * 1.2, Paint()..color = palette.plate)
      ..drawCircle(center, radius, Paint()..color = palette.success)
      ..drawCircle(
        center,
        radius,
        Paint()
          ..color = palette.wallEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = ink * 0.7,
      )
      ..drawPath(
        Path()
          ..moveTo(center.dx - radius * 0.42, center.dy)
          ..lineTo(center.dx - radius * 0.1, center.dy + radius * 0.36)
          ..lineTo(center.dx + radius * 0.46, center.dy - radius * 0.36),
        Paint()
          ..color = palette.plate
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.4, radius * 0.28)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
  }

  /// Flutter has no dashed-stroke API; this walks the path and keeps the
  /// on-segments.
  static Path _dashed(Path source, double dash, double gap) {
    final result = Path();
    for (final metric in source.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dash, metric.length);
        result.addPath(metric.extractPath(distance, next), Offset.zero);
        distance = next + gap;
      }
    }
    return result;
  }

  @override
  bool shouldRepaint(BoardPainter oldDelegate) => true;
}

/// Facing angle in radians used by [RobotPose], where north is `0`.
double angleFor(Direction direction) => switch (direction) {
  Direction.north => 0,
  Direction.east => math.pi / 2,
  Direction.south => math.pi,
  Direction.west => -math.pi / 2,
};
