import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'courier_colors.dart';

/// The shape a [CourierFocusRing] follows.
enum CourierFocusShape {
  /// The control's own box with its corner radius: a key, a card, a slot.
  rounded,

  /// A circle round the middle of the box: a bare icon on a plaque -- the back
  /// arrow, the globe, the About i -- whose ink is a circle too.
  circle,
}

/// Where the keyboard is (D-069).
///
/// An accent line drawn a little way outside the control, with the page or the
/// console showing between the two. It is the mark the game already uses for
/// "this one": the selected program row's edge and the stuck pointer's border
/// are the same blue. It is not a face colour, so the blue key under it stays
/// the one primary action on the screen, and it sits outside the iron rim, so
/// it never has to win against the rim's dark ink to be seen.
///
/// Shown only while the keyboard is being used, the way a browser shows
/// `:focus-visible`. A click or a tap never draws it; Tab does. It does not
/// animate in or out: `docs/UI_MATERIAL_SYSTEM.md` has no idle animations, and
/// a ring that faded would be a moment where the player cannot tell where the
/// keyboard is.
///
/// It replaces Material's own focus wash, which is a 12% black veil: on the
/// orange command key that is the soot the owner already rejected for hover.
/// A control wrapped in this passes `focusColor: Colors.transparent` to its
/// ink.
class CourierFocusRing extends StatefulWidget {
  const CourierFocusRing({
    required this.child,
    this.radius = 10,
    this.shape = CourierFocusShape.rounded,
    this.outset = gap,
    this.circleRadius,
    this.node,
    super.key,
  });

  final Widget child;

  /// The control's own corner radius. The ring's corners are concentric with
  /// it, so the gap between them is even all the way round.
  final double radius;
  final CourierFocusShape shape;

  /// From the control's box to the inside of the line. Negative draws the ring
  /// inside the box, for a control whose edge is the edge of something that
  /// clips -- a row in a scrolling sheet.
  final double outset;

  /// The circle's radius to the middle of the line, for
  /// [CourierFocusShape.circle]. Defaults to half the box's longer side plus
  /// [outset].
  final double? circleRadius;

  /// The node whose own focus the ring shows, when the control has focusable
  /// controls inside it. A program row is selected from the keyboard and holds
  /// slots that are keys themselves; ringing it whenever anything inside it had
  /// focus would draw two rings, one round the row and one round the slot.
  ///
  /// Null watches the subtree, which is right for a key with nothing focusable
  /// inside it.
  final FocusNode? node;

  /// The line's width: two logical pixels and a half, above the two that
  /// WCAG 2.4.13 asks of a focus indicator.
  static const stroke = 2.5;

  /// Between the control's edge and the ring. Wide enough that the rim and the
  /// ring read as two lines, narrow enough to fit the 6 dp between two program
  /// slots without touching the next one.
  static const gap = 2.0;

  /// Page kept showing beyond the ring when the keyboard brings a control into
  /// view, so the ring does not end exactly on the edge that clips it.
  static const clearance = 4.0;

  @override
  State<CourierFocusRing> createState() => _CourierFocusRingState();
}

class _CourierFocusRingState extends State<CourierFocusRing> {
  bool _focused = false;
  bool _keyboard = _keyboardMode();

  static bool _keyboardMode() =>
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_onHighlightMode);
    widget.node?.addListener(_onNode);
    _focused = widget.node?.hasPrimaryFocus ?? false;
  }

  @override
  void didUpdateWidget(CourierFocusRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.node != widget.node) {
      oldWidget.node?.removeListener(_onNode);
      widget.node?.addListener(_onNode);
      _focused = widget.node?.hasPrimaryFocus ?? false;
    }
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_onHighlightMode);
    widget.node?.removeListener(_onNode);
    super.dispose();
  }

  void _onHighlightMode(FocusHighlightMode mode) {
    final keyboard = mode == FocusHighlightMode.traditional;
    if (keyboard != _keyboard && mounted) {
      setState(() => _keyboard = keyboard);
    }
  }

  void _onNode() => _setFocused(widget.node!.hasPrimaryFocus);

  void _setFocused(bool focused) {
    if (focused != _focused && mounted) {
      setState(() => _focused = focused);
      if (focused && _keyboard) {
        _reveal();
      }
    }
  }

  /// Scrolls the whole ring into view, not only the control inside it.
  ///
  /// Tab scrolls a control that is out of sight just until its own box meets
  /// the edge of what scrolls, and the ring stands outside that box, so it was
  /// cut off along that edge: on every level card below the fold, and on a key
  /// at the bottom of the console's scrolling part. A key the screen hands the
  /// keyboard to is not scrolled to at all. So the ring asks for its own
  /// bounds, and [CourierFocusRing.clearance] beyond them, to be shown. Where
  /// they already are, nothing moves.
  void _reveal() {
    if (_showRing()) {
      return;
    }
    // Not laid out yet, or asked in the middle of a frame: once it is drawn.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _focused && _keyboard) {
        _showRing();
      }
    });
  }

  /// Brings the ring into view, and says whether it could.
  bool _showRing() {
    final box = context.findRenderObject();
    if (box is! RenderBox ||
        !box.attached ||
        !box.hasSize ||
        SchedulerBinding.instance.schedulerPhase ==
            SchedulerPhase.persistentCallbacks) {
      return false;
    }
    box.showOnScreen(
      rect: _FocusRingPainter.bounds(
        box.size,
        shape: widget.shape,
        outset: widget.outset,
        circleRadius: widget.circleRadius,
      ).inflate(CourierFocusRing.clearance),
    );
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final ring = CustomPaint(
      foregroundPainter: _FocusRingPainter(
        visible: _focused && _keyboard,
        color: CourierColors.of(context).accent,
        radius: widget.radius,
        shape: widget.shape,
        outset: widget.outset,
        circleRadius: widget.circleRadius,
      ),
      child: widget.child,
    );
    if (widget.node != null) {
      return ring;
    }
    return Focus(
      // Only listens. It takes no focus, is no Tab stop and says nothing to a
      // screen reader: the control inside it is all of those.
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: _setFocused,
      child: ring,
    );
  }
}

class _FocusRingPainter extends CustomPainter {
  const _FocusRingPainter({
    required this.visible,
    required this.color,
    required this.radius,
    required this.shape,
    required this.outset,
    required this.circleRadius,
  });

  final bool visible;
  final Color color;
  final double radius;
  final CourierFocusShape shape;
  final double outset;
  final double? circleRadius;

  /// The control's box and the ring's outer edge together, in the box's own
  /// coordinates.
  static Rect bounds(
    Size size, {
    required CourierFocusShape shape,
    required double outset,
    required double? circleRadius,
  }) {
    final box = Offset.zero & size;
    const half = CourierFocusRing.stroke / 2;
    return box.expandToInclude(switch (shape) {
      CourierFocusShape.circle => Rect.fromCircle(
        center: box.center,
        radius: (circleRadius ?? size.longestSide / 2 + outset + half) + half,
      ),
      CourierFocusShape.rounded => box.inflate(
        outset + CourierFocusRing.stroke,
      ),
    });
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (!visible || size.isEmpty) {
      return;
    }
    const half = CourierFocusRing.stroke / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = CourierFocusRing.stroke
      ..color = color;
    switch (shape) {
      case CourierFocusShape.circle:
        canvas.drawCircle(
          size.center(Offset.zero),
          circleRadius ?? size.longestSide / 2 + outset + half,
          paint,
        );
      case CourierFocusShape.rounded:
        final grow = outset + half;
        final rect = (Offset.zero & size).inflate(grow);
        final corner = (radius + grow).clamp(half, rect.shortestSide / 2);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(corner)),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(_FocusRingPainter old) =>
      old.visible != visible ||
      old.color != color ||
      old.radius != radius ||
      old.shape != shape ||
      old.outset != outset ||
      old.circleRadius != circleRadius;
}
