import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../theme/courier_colors.dart';
import '../application/game_session.dart';
import '../domain/command.dart';
import '../domain/grid_position.dart';
import '../domain/simulation.dart';
import 'board_decor.dart';
import 'board_sprites.dart';
import 'board_painter.dart';

/// Animated board.
///
/// The session publishes discrete steps; this widget interpolates between them
/// so the robot glides and turns instead of teleporting. Interpolation is
/// presentation-only and never feeds back into the simulation.
class BoardView extends StatefulWidget {
  const BoardView({required this.session, this.turned = false, super.key});

  final GameSession session;

  /// Draw the board a quarter turn clockwise from how the level is authored.
  ///
  /// Presentation only -- [session] never learns about it. See
  /// `ScreenLayout.bestBoardIn` for why the choice is a property of the box
  /// the board is given rather than of the level or the device.
  final bool turned;

  @override
  State<BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends State<BoardView> with TickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );

  /// The delivered crate being collected off the dock.
  ///
  /// Its own controller, on its own clock: the drop belongs to the step that
  /// caused it and follows playback speed, but this is the beat after the
  /// program has finished and there is no step left for it to belong to. The
  /// first 45% is the crate sitting there, which is the moment the delivery is
  /// read; the rest takes it away.
  late final AnimationController _exit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final Animation<double> _exitCurve = CurvedAnimation(
    parent: _exit,
    curve: const Interval(0.45, 1, curve: Curves.easeIn),
  );

  late RobotPose _from;
  late RobotPose _to;

  /// The corners the robot travels through this transition, [_from] first and
  /// [_to] last.
  ///
  /// Two entries for an ordinary move, which is a straight line and the case
  /// this used to assume. A belt or a sheet of ice carries the robot several
  /// cells inside one command, and interpolating straight between the ends
  /// slid it diagonally across squares it was never on -- and through the
  /// corner wherever the belt turned one.
  List<Offset> _legs = const [];
  late int _playbackSerial;
  late int _boardResetSerial;

  /// Which one-shot effect the current step transition carries. Effects fire
  /// on forward playback only: rewinding past a pickup is not a pickup.
  bool _bumping = false;

  /// Whether this step ends by being turned on a plate.
  ///
  /// It decides *when* the turn happens, not whether. A plate turns the robot
  /// as it arrives, so the drive and the turn are two things in sequence --
  /// and interpolating both across the whole step swung the robot round a
  /// curve on the way in, which reads as the robot choosing to turn rather
  /// than as the plate turning it.
  bool _spinning = false;

  /// The plate this step ends on, while [_spinning].
  GridPosition? _spinTarget;

  /// How far through the robot's quarter-turn beat the plate state is.
  ///
  /// The platform itself has no interpolated animation. The painter uses this
  /// only to swap its circular insert at the midpoint, while the robot hides
  /// the centre. The robot continues to turn smoothly above it.
  double get _plateSpin {
    final t = Curves.easeInOutCubic.transform(_controller.value);
    return ((t - _driveBeat) / (1 - _driveBeat)).clamp(0.0, 1.0);
  }

  /// How far along a carried ride the robot struck something, 0..1, or null if
  /// it did not. A slide into a balloon turns round there and comes back, and
  /// the impact belongs at the turn rather than at either end.
  double? _bounce;
  bool _picking = false;
  bool _delivering = false;
  bool _moving = false;
  bool _turning = false;

  /// The parcel is removed from the board the instant it is picked up, so the
  /// cell it left is remembered for the length of the pickup animation.
  GridPosition? _shownParcel;
  GridPosition? _parcelBeingPicked;
  GridPosition? _burstingBalloon;
  Set<GridPosition> _shownPopped = const {};
  int _stepCount = 0;

  /// Chosen once from the level, never per frame: a floor that reshuffled its
  /// litter while the player was reading the board would be worse than a bare
  /// one.
  late BoardDecor _decor;

  /// Mirrors the platform "remove animations" accessibility setting. When it is
  /// on the board jumps between states instead of interpolating.
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _decor = BoardDecor.forLevel(widget.session.level);
    _snapToSession();
    widget.session.addListener(_onSessionChanged);
    // Fire and forget: the board draws itself meanwhile and swaps in the art
    // when it arrives. Nothing blocks on this, so a slow decode cannot delay
    // the first frame.
    unawaited(_loadSprites());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  }

  @override
  void didUpdateWidget(BoardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(_onSessionChanged);
      widget.session.addListener(_onSessionChanged);
      _decor = BoardDecor.forLevel(widget.session.level);
      _snapToSession();
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    _controller.dispose();
    _exit.dispose();
    super.dispose();
  }

  void _onSessionChanged() {
    final session = widget.session;
    if (session.boardResetSerial != _boardResetSerial) {
      setState(_snapToSession);
      return;
    }
    if (session.playbackSerial == _playbackSerial) {
      // Speed changes, outcome publication and edits repaint without moving.
      setState(() {});
      return;
    }

    final previous = _currentPose();
    final target = _poseFor(session);
    final forward = session.executedStepCount > _stepCount;
    // The step that changed is the higher of the two counts, minus one: going
    // forward that is the one just run, going back the one being undone.
    // Computed out here, because _stepCount is overwritten below.
    final changed = math.max(session.executedStepCount, _stepCount) - 1;
    final popped = Set<GridPosition>.of(session.visibleState.poppedBalloons);
    final newlyPopped = popped.difference(_shownPopped);
    setState(() {
      _playbackSerial = session.playbackSerial;
      _stepCount = session.executedStepCount;
      _from = previous;
      _legs = _legsFor(previous, stepIndex: changed, forward: forward);
      _to = RobotPose(
        x: target.x,
        y: target.y,
        // Turn the short way round, continuing from wherever the robot is.
        angle: previous.angle + _shortestTurn(previous.angle, target.angle),
        carrying: target.carrying,
      );
      // A robot thrown back off the ice by a balloon ends where it started, so
      // "did not move" is not enough to tell a collision from a bounce: the
      // first hit nothing and stayed, the second drove into something and came
      // back. Only the first is a collision in place; the bounce has its own
      // hit, part-way along, and _bounce carries where.
      _bumping =
          forward &&
          session.activeCommand == RobotCommand.forward &&
          previous.x == target.x &&
          previous.y == target.y &&
          _legs.length < 2;
      // Ends on a plate, having actually moved and actually turned. That is
      // the case where the drive and the turn are two things in sequence
      // rather than one blended motion.
      _spinTarget = GridPosition(target.x.round(), target.y.round());
      _spinning =
          forward &&
          (previous.x != target.x || previous.y != target.y) &&
          (previous.angle - _to.angle).abs() > 0.001 &&
          session.level.turntables.containsKey(
            GridPosition(target.x.round(), target.y.round()),
          );
      _bounce = _bounceAlong(_legs);
      _moving = forward && (previous.x != target.x || previous.y != target.y);
      _turning =
          forward &&
          previous.x == target.x &&
          previous.y == target.y &&
          (previous.angle - target.angle).abs() > 0.001;
      _picking = forward && !previous.carrying && target.carrying;
      _delivering =
          forward && previous.carrying && session.visibleState.delivered;
      _parcelBeingPicked = _picking ? _shownParcel : null;
      _shownParcel = session.visibleState.parcelPosition;
      _burstingBalloon = forward && newlyPopped.isNotEmpty
          ? newlyPopped.first
          : null;
      _shownPopped = popped;
      // Movement lands slightly before the next instruction so each step reads
      // as a discrete action rather than one continuous slide.
      _controller.duration = session.stepDuration * 0.82;
    });
    if (_reduceMotion) {
      _controller.value = 1;
      if (_delivering) {
        _exit.value = 1;
      }
    } else {
      final run = _controller.forward(from: 0);
      if (_delivering) {
        // After the drop lands, not during it.
        run.whenCompleteOrCancel(() {
          if (mounted && widget.session.visibleState.delivered) {
            _exit.forward(from: 0);
          }
        });
      }
    }
  }

  /// The corners of this transition, in grid coordinates.
  ///
  /// Rewinding walks the same corners backwards: the robot retraces the belt
  /// rather than cutting back across it.
  List<Offset> _legsFor(
    RobotPose from, {
    required int stepIndex,
    required bool forward,
  }) {
    final carried = widget.session.traversedAt(stepIndex);
    if (carried.length < 2) {
      return const [];
    }
    final cells = [
      for (final cell in carried) Offset(cell.x.toDouble(), cell.y.toDouble()),
    ];
    final legs = <Offset>[Offset(from.x, from.y), ...cells];
    if (!forward) {
      // The step being undone is the one the cursor just left, so its cells
      // still describe the way -- read the other way round.
      final undone = legs.reversed.toList();
      return [Offset(from.x, from.y), ...undone.skip(1)];
    }
    return legs;
  }

  /// Where a polyline doubles back on itself, as a fraction of its length.
  ///
  /// The robot slid up to something, hit it, and was thrown back down its own
  /// path: the one corner where the direction reverses is the moment of impact.
  /// Null when the ride never turns round.
  static double? _bounceAlong(List<Offset> legs) {
    if (legs.length < 3) {
      return null;
    }
    var total = 0.0;
    var upTo = 0.0;
    var found = false;
    for (var i = 1; i < legs.length; i++) {
      final leg = legs[i] - legs[i - 1];
      if (!found && i >= 2) {
        final before = legs[i - 1] - legs[i - 2];
        // Reversed: the dot product of two opposite one-cell steps is negative.
        if (before.dx * leg.dx + before.dy * leg.dy < 0) {
          found = true;
          upTo = total;
        }
      }
      total += leg.distance;
    }
    if (!found || total == 0) {
      return null;
    }
    return upTo / total;
  }

  /// The collision beat around the turn, as a 0..1 bump for the painter.
  double _bounceBeat(double t) {
    final at = _bounce;
    if (at == null) {
      return 0;
    }
    // A short beat centred on the turn, so the robot noses into the balloon and
    // recoils out of it rather than jolting at one end of a ride it survived.
    const half = 0.16;
    final distance = (t - at).abs();
    if (distance >= half) {
      return 0;
    }
    return 1 - distance / half;
  }

  void _snapToSession() {
    final session = widget.session;
    _playbackSerial = session.playbackSerial;
    _boardResetSerial = session.boardResetSerial;
    _stepCount = session.executedStepCount;
    _shownParcel = session.visibleState.parcelPosition;
    _parcelBeingPicked = null;
    _burstingBalloon = null;
    _shownPopped = Set<GridPosition>.of(session.visibleState.poppedBalloons);
    _to = _poseFor(session);
    _from = _to;
    _bumping = false;
    _spinning = false;
    _spinTarget = null;
    _bounce = null;
    _picking = false;
    _delivering = false;
    _moving = false;
    _turning = false;
    _legs = const [];
    _controller.value = 1;
    // A board that is reset, or rewound past the drop, has its crate back.
    _exit.value = session.visibleState.delivered ? 1 : 0;
  }

  RobotPose _poseFor(GameSession session) {
    final state = session.visibleState;
    return RobotPose(
      x: state.position.x.toDouble(),
      y: state.position.y.toDouble(),
      angle: angleFor(state.direction),
      carrying: state.carryingParcel,
    );
  }

  RobotPose _currentPose() {
    final t = Curves.easeInOutCubic.transform(_controller.value);
    final carrying = t < _crateHandoff ? _from.carrying : _to.carrying;
    if (_legs.length < 2) {
      // Drive, then turn. On a plate the two are consecutive: the robot runs
      // straight in, stops, and is turned where it stands. Everywhere else
      // they are the same beat and this collapses to a plain interpolation.
      final drive = _spinning ? (t / _driveBeat).clamp(0.0, 1.0) : t;
      final spin = _spinning
          ? ((t - _driveBeat) / (1 - _driveBeat)).clamp(0.0, 1.0)
          : t;
      return RobotPose(
        x: _from.x + (_to.x - _from.x) * drive,
        y: _from.y + (_to.y - _from.y) * drive,
        angle: _from.angle + (_to.angle - _from.angle) * spin,
        carrying: carrying,
      );
    }

    // Walked by distance, not by leg, so the robot keeps one speed along the
    // whole ride instead of pausing at every corner.
    final lengths = <double>[];
    var total = 0.0;
    for (var i = 1; i < _legs.length; i++) {
      final length = (_legs[i] - _legs[i - 1]).distance;
      lengths.add(length);
      total += length;
    }
    if (total == 0) {
      return RobotPose(
        x: _to.x,
        y: _to.y,
        angle: _to.angle,
        carrying: carrying,
      );
    }

    var travelled = t * total;
    var index = 0;
    while (index < lengths.length - 1 && travelled > lengths[index]) {
      travelled -= lengths[index];
      index++;
    }
    final leg = lengths[index];
    final along = leg == 0 ? 0.0 : (travelled / leg).clamp(0.0, 1.0);
    final at = Offset.lerp(_legs[index], _legs[index + 1], along)!;

    // Carried, not driven, so it does not turn (D-057). A run of belt cells is
    // a run of belts rather than one bent ribbon, and a thing handed from one
    // to the next does not come out rotated -- it rides a corner facing
    // whatever way it boarded and is set down still facing that way. Any angle
    // in this transition is the player's own turn, so it runs over the whole
    // ride like every other pose change.
    final angle = _from.angle + (_to.angle - _from.angle) * t;

    return RobotPose(x: at.dx, y: at.dy, angle: angle, carrying: carrying);
  }

  /// The instant the crate changes hands. Collecting and dropping animate the
  /// hand-off; every other transition swaps immediately, so exactly one crate
  /// is ever on screen.
  double get _crateHandoff => _picking || _delivering ? _pickupBeat : 0;

  /// Fraction of a step spent driving onto a plate, before the turn starts.
  ///
  /// Not half: arriving has to look finished before the plate acts, or the two
  /// read as one swerve again.
  static const _driveBeat = 0.62;

  /// Fraction of a step over which a collected parcel moves into the robot.
  static const _pickupBeat = 0.55;

  static double _shortestTurn(double from, double to) {
    var delta = (to - from) % (math.pi * 2);
    if (delta > math.pi) {
      delta -= math.pi * 2;
    }
    if (delta < -math.pi) {
      delta += math.pi * 2;
    }
    return delta;
  }

  /// Where a run ended against something, once it has.
  ///
  /// One record for both causes. Which of them it was — a wall ahead, or no
  /// board ahead — is a question about the level, and the board answers it by
  /// looking at the two cells rather than being told.
  BoardCrash? _crash() {
    final session = widget.session;
    if (session.outcome != SimulationOutcome.blocked) {
      return null;
    }
    final state = session.visibleState;
    return BoardCrash(
      from: state.position,
      into: state.position + state.direction.delta,
    );
  }

  /// The raster art. Empty until it loads, and empty for good if the files are
  /// not drawn yet — the painter falls back cell by cell, so nothing waits on
  /// this and no frame is ever blank because of it.
  BoardSprites _sprites = BoardSprites.empty;

  Future<void> _loadSprites() async {
    final loaded = await BoardSprites.load();
    if (mounted &&
        (loaded.hasFloor ||
            loaded.hasPaper ||
            loaded.hasMaterials ||
            loaded.hasTurntables)) {
      setState(() => _sprites = loaded);
    }
  }

  /// A frame turned a quarter clockwise, with its decoration regenerated for
  /// the turned board so pebbles do not sit half off the floor.
  BoardFrame _turn(BoardFrame frame) {
    final turned = frame.turnedClockwise();
    return BoardFrame(
      level: turned.level,
      decor: BoardDecor.forLevel(turned.level),
      pose: turned.pose,
      parcelPosition: turned.parcelPosition,
      delivered: turned.delivered,
      trail: turned.trail,
      popped: turned.popped,
      burstingBalloon: turned.burstingBalloon,
      crash: turned.crash,
      spinningPlate: turned.spinningPlate,
      plateSpin: turned.plateSpin,
      turntableQuarterTurns: turned.turntableQuarterTurns,
      motion: turned.motion,
      moving: turned.moving,
      turning: turned.turning,
      turnDirection: turned.turnDirection,
      collisionAnimating: turned.collisionAnimating,
      bump: turned.bump,
      pickup: turned.pickup,
      delivery: turned.delivery,
      deliveredExit: turned.deliveredExit,
      burst: turned.burst,
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    final palette = CourierColors.of(context).board;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_controller, _exit]),
        builder: (context, _) {
          final t = _controller.value;
          // The loose crate hands over to the carried crate at one exact
          // instant. Keeping both visible until the end made pickup briefly
          // look like the parcel duplicated.
          final collecting = _picking && t < _pickupBeat;
          final frame = BoardFrame(
            level: session.level,
            decor: _decor,
            pose: _currentPose(),
            parcelPosition: collecting
                ? _parcelBeingPicked
                : session.visibleState.parcelPosition,
            delivered:
                session.visibleState.delivered &&
                (!_delivering || _controller.value >= _pickupBeat),
            trail: session.visitedPath,
            popped: session.visibleState.poppedBalloons,
            burstingBalloon: _burstingBalloon,
            crash: _crash(),
            spinningPlate: _spinning ? _spinTarget : null,
            plateSpin: _spinning ? _plateSpin : 0,
            turntableQuarterTurns: session.turntableQuarterTurns,
            motion: t,
            moving: _moving,
            turning: _turning,
            turnDirection: _turning ? (_to.angle - _from.angle).sign : 0,
            collisionAnimating: _bumping && _controller.isAnimating,
            bump: _bumping ? t : _bounceBeat(t),
            pickup: collecting ? math.min(1, t / _pickupBeat) : 0,
            delivery: _delivering ? t : 0,
            deliveredExit: _exitCurve.value,
            burst: _burstingBalloon == null ? 0 : t,
          );
          return CustomPaint(
            size: Size.infinite,
            painter: BoardPainter(
              palette: palette,
              sprites: _sprites,
              devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
              // The decor is rebuilt from the turned level rather than carried
              // through the turn, because it is derived from the level and
              // regenerating is cheaper than mapping it.
              frame: widget.turned ? _turn(frame) : frame,
            ),
          );
        },
      ),
    );
  }
}
