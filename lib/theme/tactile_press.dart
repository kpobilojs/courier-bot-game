import 'package:flutter/material.dart';

/// Adds a short, physical press beat without owning the tap itself.
///
/// The child keeps its native [InkWell], button, keyboard and semantics
/// behaviour. This wrapper only responds to the same pointer contact by moving
/// the painted surface down into its shadow. It therefore works consistently
/// for command stickers, program slots, transport controls and level cards.
class TactilePress extends StatefulWidget {
  const TactilePress({
    this.child,
    this.builder,
    this.enabled = true,
    this.held = false,
    this.depth = 0.045,
    this.pressedScale = 0.975,
    this.shadowColor,
    this.shadowOffset = const Offset(0, 3),
    this.shadowBlurRadius = 1,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
    super.key,
  }) : assert(child != null || builder != null);

  final Widget? child;

  /// Builds the moving face when its material needs to react to pointer-down.
  /// The interactive child inside still owns tap, keyboard and semantics.
  final Widget Function(BuildContext context, bool pressed)? builder;
  final bool enabled;

  /// Holds the key down from outside, with no pointer on it.
  ///
  /// For the demonstration, which presses the console's own keys: a chip that
  /// lands with nothing visibly moving teaches that programs write themselves.
  final bool held;

  /// Vertical travel as a fraction of the child's height.
  final double depth;
  final double pressedScale;

  /// Optional fixed contact shadow. Unlike a shadow baked into [child], this
  /// does not move, so the face visibly closes over it when pressed.
  final Color? shadowColor;
  final Offset shadowOffset;
  final double shadowBlurRadius;
  final BorderRadius borderRadius;

  @override
  State<TactilePress> createState() => _TactilePressState();
}

class _TactilePressState extends State<TactilePress> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || value == _pressed) {
      return;
    }
    setState(() => _pressed = value);
  }

  @override
  void didUpdateWidget(TactilePress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pressed) {
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final pressed = widget.enabled && (_pressed || widget.held);
    final duration = reduceMotion
        ? Duration.zero
        : Duration(milliseconds: pressed ? 80 : 115);
    final curve = pressed ? Curves.easeInCubic : Curves.easeOutCubic;
    final face = widget.builder?.call(context, pressed) ?? widget.child!;
    final movingFace = AnimatedSlide(
      duration: duration,
      curve: curve,
      offset: Offset(0, pressed ? widget.depth : 0),
      child: AnimatedScale(
        duration: duration,
        curve: curve,
        scale: pressed ? widget.pressedScale : 1,
        child: face,
      ),
    );

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: widget.enabled ? (_) => _setPressed(true) : null,
      onPointerUp: widget.enabled ? (_) => _setPressed(false) : null,
      onPointerCancel: widget.enabled ? (_) => _setPressed(false) : null,
      child: widget.shadowColor == null
          ? movingFace
          : Stack(
              clipBehavior: Clip.none,
              // The shadow is Positioned.fill, so it is the size of this box
              // whatever the face does. Under the default loose fit the face
              // is free to be smaller than the box, and then the shadow is not
              // under it -- it is beside it. A filled program slot given a
              // tight 44 dp box collapsed to the size of its glyph and sat in
              // the top-left corner of its own shadow.
              //
              // Passthrough rather than expand: a tight box makes the face
              // fill it, and a loose or unbounded one -- the run bar's action
              // button has no fixed height -- still sizes to its content.
              fit: StackFit.passthrough,
              children: [
                Positioned.fill(
                  child: Transform.translate(
                    offset: widget.shadowOffset,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: widget.borderRadius,
                        boxShadow: [
                          BoxShadow(
                            color: widget.shadowColor!,
                            blurRadius: widget.shadowBlurRadius,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                movingFace,
              ],
            ),
    );
  }
}
