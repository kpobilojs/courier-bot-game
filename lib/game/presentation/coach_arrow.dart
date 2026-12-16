import 'package:flutter/widgets.dart';

import '../../theme/courier_colors.dart';

/// A bouncing arrow that points down at the one control the player should
/// press next (D-066).
///
/// It is drawn **inside** the widget it points at rather than positioned over
/// the screen from outside. An overlay would need the target's global
/// rectangle, which changes with every layout the game already supports —
/// three text scales, a command pad that wraps to two rows in German, a board
/// that turns a quarter — and a pointer that is even slightly off is worse
/// than none, because it points at the wrong key with total confidence.
/// Living in the target's own stack, it cannot be wrong about where the target
/// is.
///
/// No words, deliberately. The lesson this belongs to exists because the entry
/// barrier turned out to be linguistic (D-060), so the pointer that replaced
/// it must not reintroduce one.
///
/// With the platform's "remove animations" setting on, the arrow stands still
/// at the top of its swing (D-069). It still hangs over the asked key and still
/// moves on when the lesson does: what goes is the bounce, which is motion for
/// its own sake, and `docs/UI_MATERIAL_SYSTEM.md` allows no idle animation.
class CoachArrow extends StatefulWidget {
  const CoachArrow({super.key, required this.child, required this.pointing});

  final Widget child;

  /// Whether this is the control being asked for right now.
  final bool pointing;

  @override
  State<CoachArrow> createState() => _CoachArrowState();
}

/// How far the arrow travels between the top and the bottom of its swing, and
/// how long one half-swing takes.
///
/// Both were raised by about a third on the owner's look at the deployed
/// build: at 6 points and 900 ms the arrow read as hovering rather than as
/// insisting. Frequency up a third is the period *divided* by 1.3, not
/// multiplied -- 900 becomes 690, and getting that backwards would have made
/// it calmer while the note said otherwise.
const double _bounceTravel = 8;
const Duration _bouncePeriod = Duration(milliseconds: 690);

class _CoachArrowState extends State<CoachArrow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _bouncePeriod,
  );

  /// Whether the platform asks for no motion. Read from the [MediaQuery], so a
  /// player who switches it on mid-lesson stops the arrow where it rests.
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _follow();
  }

  @override
  void didUpdateWidget(CoachArrow old) {
    super.didUpdateWidget(old);
    if (widget.pointing != old.pointing) {
      _follow();
    }
  }

  /// Bounces while it points and motion is allowed, and rests otherwise.
  void _follow() {
    if (widget.pointing && !_still) {
      if (!_controller.isAnimating) {
        _controller.repeat(reverse: true);
      }
      return;
    }
    // Stop where it started rather than wherever the bounce had got to, so a
    // key that stops being the target does not leave a frozen arrow at a
    // random height for the frame before it disappears, and an arrow told to
    // stand still stands at its rest position rather than mid-swing.
    _controller.stop();
    _controller.value = 0;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);

    return Stack(
      // The arrow hangs above the key and must be allowed to. Clipping it to
      // the key's box would cut the thing off at the ankles.
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      // The key is given exactly what it would be given without the arrow.
      fit: StackFit.passthrough,
      // A stack whether it points or not, with the key always its first child.
      // Returning the bare key when it did not point rebuilt the key from
      // nothing each time the arrow arrived or left, and a key rebuilt from
      // nothing has lost the keyboard's focus (D-069).
      children: [
        widget.child,
        if (widget.pointing)
          Positioned(
            top: -30,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final bounce = Curves.easeInOut.transform(_controller.value);
                  return Transform.translate(
                    // The travel, not the tempo. Raised from 6 on the owner's
                    // look at the deployed build: at 6 the arrow read as
                    // hovering rather than as insisting.
                    //
                    // It grows downward only -- the rest position is the top
                    // of the swing -- so the clearance above, where the slot
                    // row is, does not change. The extra travel is spent
                    // poking a couple of points into the key it points at,
                    // which is the end that should be crowded.
                    offset: Offset(0, bounce * _bounceTravel),
                    child: CustomPaint(
                      size: const Size(22, 24),
                      painter: _ArrowPainter(
                        fill: colors.accent,
                        ink: colors.outline,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

/// A downward arrow in the game's own relief language: ink outline, flat fill,
/// lit from the top of the screen like everything else on the board.
class _ArrowPainter extends CustomPainter {
  const _ArrowPainter({required this.fill, required this.ink});

  final Color fill;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final shaft = w * 0.34;

    final path = Path()
      ..moveTo(w / 2, h)
      ..lineTo(0, h * 0.45)
      ..lineTo((w - shaft) / 2, h * 0.45)
      ..lineTo((w - shaft) / 2, 0)
      ..lineTo((w + shaft) / 2, 0)
      ..lineTo((w + shaft) / 2, h * 0.45)
      ..lineTo(w, h * 0.45)
      ..close();

    canvas.drawPath(
      path.shift(const Offset(0, 2)),
      Paint()..color = ink.withValues(alpha: 0.18),
    );
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = ink,
    );
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.fill != fill || old.ink != ink;
}
