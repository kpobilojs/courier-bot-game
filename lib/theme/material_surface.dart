import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'courier_colors.dart';
import 'focus_ring.dart';
import 'tactile_press.dart';

/// Functional face treatments built on the one V02 iron-and-maple structure.
enum CourierSurfaceTone {
  maple,
  accent,
  success,
  danger,
  recessed,

  /// The command keys. The only control on the board screen that is not maple,
  /// and the only tone that carries its own rim.
  command,

  /// The console: the shell everything else stands on.
  ///
  /// Flat, without grain, and exactly the colour a [CourierQuietPanel] comes
  /// out at on maple -- the backing under MAIN and P1. In the accepted V02
  /// sheet the service panel is the quietest thing on the screen, and that is
  /// what lets the keys read as objects standing on something rather than as
  /// more of the same.
  shell,
}

/// The accepted V02 raised surface (D-046).
///
/// Geometry remains scalable Flutter code. The painter supplies deterministic
/// maple grain, the iron rim, fixed upper-left light and edge wear below the
/// real widget tree, so text, ink response, keyboard input and semantics stay
/// native.
class CourierMaterialSurface extends StatelessWidget {
  const CourierMaterialSurface({
    required this.child,
    this.tone = CourierSurfaceTone.maple,
    this.radius = 11,
    this.rimWidth = 5,
    this.padding = EdgeInsets.zero,
    this.quiet = false,
    this.selected = false,
    this.disabled = false,
    this.pressed = false,
    this.hovered = false,
    this.hairline = false,
    this.fasteners = false,
    this.drawShadow = true,
    this.shadowDepth = 4,
    this.seed = 0,
    super.key,
  });

  final Widget child;
  final CourierSurfaceTone tone;
  final double radius;
  final double rimWidth;
  final EdgeInsetsGeometry padding;
  final bool quiet;
  final bool selected;
  final bool disabled;
  final bool pressed;

  /// Whether a pointer is over this surface.
  ///
  /// Only the command tone does anything with it, and only to its rim: the face
  /// has no room to move without spending the label's contrast, and the rim has
  /// plenty.
  final bool hovered;

  /// Draw the edge as a thin line in the empty slot's tan rather than as a band
  /// of iron.
  ///
  /// For the things that are not controls. A program slot is a step the player
  /// wrote down, not a key: given the iron edge, a finished row of them looked
  /// like ten buttons nobody can press.
  final bool hairline;
  final bool fasteners;
  final bool drawShadow;
  final double shadowDepth;
  final int seed;

  /// A fastener is one physical part, so it is one size on every panel.
  /// Sizing it from the panel gave the level-list header screws half again the
  /// size of the game header's, and a column of panels then read as a collage
  /// of parts rather than as one machined set.
  static const fastenerHead = 4.2;

  /// Metal a fastener keeps clear of the face's own corner arc.
  static const fastenerClearance = 1.4;

  /// Where the four fasteners go on a panel [body] whose outer corner arc has
  /// radius [corner] and whose face starts [inset] in from the edge.
  ///
  /// On the centre of the corner arc. That point is the only one in a rounded
  /// corner equidistant from both edges, so the metal reads as even all the
  /// way round the head.
  ///
  /// The previous placement was a flat 8-12 px drop from each edge that never
  /// referred to the radius: on an 18 px corner the screws landed 6 px off the
  /// arc's centre and crowded the bend, and changing a panel's radius moved
  /// them somewhere else again. Nothing lined up with anything, and that is
  /// what it looked like.
  ///
  /// Empty when the corner is too tight to hold a head with clearance. The
  /// face's corner arc is concentric with the outer one -- both are centred on
  /// this same point -- so that test is exactly "does the head fit inside the
  /// face's corner", and a head that does not fit would sit half on the rim.
  static List<Offset> fastenerCentres(Rect body, double corner, double inset) {
    if (corner - inset < fastenerHead + fastenerClearance) {
      return const [];
    }
    return [
      Offset(body.left + corner, body.top + corner),
      Offset(body.right - corner, body.top + corner),
      Offset(body.left + corner, body.bottom - corner),
      Offset(body.right - corner, body.bottom - corner),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    return RepaintBoundary(
      child: CustomPaint(
        painter: _CourierMaterialPainter(
          colors: colors,
          tone: tone,
          radius: radius,
          rimWidth: rimWidth,
          quiet: quiet,
          selected: selected,
          disabled: disabled,
          pressed: pressed,
          hovered: hovered,
          hairline: hairline,
          fasteners: fasteners,
          drawShadow: drawShadow,
          shadowDepth: shadowDepth,
          seed: seed,
        ),
        child: Padding(padding: _frame.add(padding), child: child),
      ),
    );
  }

  /// The rim and the shadow, which the painter draws *inside* the widget's box.
  ///
  /// [padding] is measured from the face, not from the outer edge, and this is
  /// what makes that true. It could not be the caller's job: the console asks
  /// for a 5 px rim and a 4 px shadow, so its run bar's bottom padding was
  /// spent on those before it reached the face and the buttons came out flush
  /// against the frame. Every caller had a different rim, so every panel had a
  /// different real inset, which is what "the gaps are all different" was.
  ///
  /// The painter clamps both terms down on a small surface and never up, so
  /// these are upper bounds and content always lands inside the face.
  EdgeInsets get _frame {
    final rim = math.max(2.5, rimWidth);
    return EdgeInsets.fromLTRB(
      rim,
      rim,
      rim,
      rim + (drawShadow ? shadowDepth : 0),
    );
  }
}

/// A panel that is information rather than hardware.
///
/// The iron-and-maple surface says "this is a machined part, push it". An
/// instruction line is neither, and a *pinned* instruction was worse than that:
/// it was a [CourierPressSurface] with `enabled: false`, so it painted through
/// the disabled face -- a brown gradient down to 42% hard shadow, under the
/// disabled rim. On levels 1 and 2, the first two panels a new player ever
/// reads, the manual looked like a broken button.
///
/// So a quiet panel borrows the empty command slot's treatment, which was
/// already the house answer to "quiet, and still tappable": a hairline border,
/// a wash of white, and nothing else. No rim, no gradient, no shadow, and no
/// disabled state, because there is nothing here to disable.
class CourierQuietPanel extends StatelessWidget {
  const CourierQuietPanel({
    required this.child,
    this.radius = 10,
    this.padding = EdgeInsets.zero,
    this.selected = false,
    super.key,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  /// Draws the border in the accent colour. For the one panel the game is
  /// actively pointing at, never as decoration.
  final bool selected;

  /// White at half strength, the owner's call.
  ///
  /// It is a wash rather than a colour: the maple behind it stays legible
  /// through it, so a quiet panel belongs to the page instead of sitting on it.
  static const wash = Color(0x80FFFFFF);

  /// Thin enough to stop being a border and start being an edge. The command
  /// slots have used exactly this since before the V02 chrome existed.
  static const hairline = 1.5;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: wash,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: selected ? colors.accent : colors.slotEmpty,
          width: hairline,
        ),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// A pressable material face whose shadow remains fixed while the face travels
/// into it. The child still owns the actual action and accessibility contract.
///
/// It also draws the keyboard's focus ring round itself when the child has
/// focus ([CourierFocusRing]). The child's ink should pass
/// `focusColor: Colors.transparent`, so the ring is the only mark.
class CourierPressSurface extends StatefulWidget {
  const CourierPressSurface({
    required this.child,
    this.tone = CourierSurfaceTone.maple,
    this.enabled = true,
    this.held = false,
    this.radius = 10,
    this.rimWidth = 4,
    this.padding = EdgeInsets.zero,
    this.quiet = false,
    this.selected = false,
    this.hairline = false,
    this.seed = 0,
    super.key,
  });

  final Widget child;
  final CourierSurfaceTone tone;
  final bool enabled;

  /// Shows the surface pressed without a pointer on it. See [TactilePress.held].
  final bool held;
  final double radius;
  final double rimWidth;
  final EdgeInsetsGeometry padding;
  final bool quiet;
  final bool selected;

  /// See [CourierMaterialSurface.hairline].
  final bool hairline;
  final int seed;

  @override
  State<CourierPressSurface> createState() => _CourierPressSurfaceState();
}

class _CourierPressSurfaceState extends State<CourierPressSurface> {
  /// Tracked here rather than by the ink response, because what reacts to it is
  /// the painted rim underneath, and the ink can only tint the face.
  bool _hovered = false;

  void _setHovered(bool value) {
    if (!widget.enabled || value == _hovered) {
      return;
    }
    setState(() => _hovered = value);
  }

  @override
  void didUpdateWidget(CourierPressSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _hovered) {
      _hovered = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    final borderRadius = BorderRadius.circular(widget.radius);
    final pressable = MouseRegion(
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: TactilePress(
        enabled: widget.enabled,
        held: widget.held,
        pressedScale: 0.985,
        // A hairline thing casts a hairline's shadow. At the key's 0.44 the
        // contact shadow was the heaviest mark left on a program slot once its
        // iron edge had gone, and a shadow that dark is the other half of
        // saying "button".
        shadowColor: colors.chromeRimShadow.withValues(
          alpha: widget.enabled
              ? widget.hairline
                    ? 0.16
                    : 0.44
              : 0,
        ),
        shadowOffset: const Offset(0, 3),
        shadowBlurRadius: 1,
        borderRadius: borderRadius,
        builder: (context, pressed) => CourierMaterialSurface(
          tone: widget.tone,
          radius: widget.radius,
          rimWidth: widget.rimWidth,
          padding: widget.padding,
          quiet: widget.quiet,
          selected: widget.selected,
          hairline: widget.hairline,
          disabled: !widget.enabled,
          pressed: pressed,
          hovered: _hovered,
          drawShadow: false,
          seed: widget.seed,
          child: widget.child,
        ),
      ),
    );
    // Where the keyboard is, round the whole key and outside its rim (D-069).
    return CourierFocusRing(radius: widget.radius, child: pressable);
  }
}

/// Deterministic, so a panel keeps the same figure between frames. `Random`
/// would give the console a different board on every repaint.
class _Lcg {
  _Lcg(this._state);

  int _state;

  double next() {
    _state = (_state * 1664525 + 1013904223) & 0x7fffffff;
    return _state / 0x7fffffff;
  }
}

class _CourierMaterialPainter extends CustomPainter {
  const _CourierMaterialPainter({
    required this.colors,
    required this.tone,
    required this.radius,
    required this.rimWidth,
    required this.quiet,
    required this.selected,
    required this.disabled,
    required this.pressed,
    required this.hovered,
    required this.hairline,
    required this.fasteners,
    required this.drawShadow,
    required this.shadowDepth,
    required this.seed,
  });

  final CourierColors colors;
  final CourierSurfaceTone tone;
  final double radius;
  final double rimWidth;
  final bool quiet;
  final bool selected;
  final bool disabled;
  final bool pressed;
  final bool hovered;
  final bool hairline;
  final bool fasteners;
  final bool drawShadow;
  final double shadowDepth;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }

    final depth = drawShadow
        ? math.min(shadowDepth, math.max(1.0, size.height * 0.08))
        : 0.0;
    final body = Rect.fromLTWH(0, 0, size.width, size.height - depth);
    final outerRadius = math.min(radius, body.shortestSide / 2);
    final outer = RRect.fromRectAndRadius(body, Radius.circular(outerRadius));

    if (drawShadow) {
      final shadow = Paint()
        ..color = colors.chromeRimShadow.withValues(
          alpha: disabled ? 0.12 : 0.34,
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.2);
      canvas.drawRRect(outer.shift(Offset(2, depth)), shadow);
    }

    final iron = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: const [0, 0.18, 0.72, 1],
        colors: disabled
            // Flat, and the colour of an empty slot. A grey gradient ring is
            // a different material from everything around it.
            ? [
                colors.slotEmpty,
                colors.slotEmpty,
                colors.slotEmpty,
                colors.slotEmpty,
              ]
            : hairline
            ? [
                colors.slotEmpty,
                colors.slotEmpty,
                colors.slotEmpty,
                colors.slotEmpty,
              ]
            : tone == CourierSurfaceTone.command
            // The rim moves with the face. An orange key inside the iron rim
            // is a maple key that has been recoloured.
            //
            // Under the cursor the ramp shifts one step up, so the metal is lit
            // rather than repainted. It is the long lever: the face wash moves
            // the key's separation from the console 1.73:1 to 1.79:1, and this
            // moves the rim's own contrast with the panel 6.95:1 to 3.48:1. It
            // costs a softer outline -- rim against face falls 4.01:1 to
            // 2.01:1 -- which is the trade the owner chose after seeing both.
            ? hovered && !disabled
                  ? [
                      colors.commandRimLit,
                      colors.commandRimHighlight,
                      colors.commandRimHighlight,
                      colors.commandRim,
                    ]
                  : [
                      colors.commandRimHighlight,
                      colors.commandRim,
                      colors.commandRim,
                      colors.commandRimShadow,
                    ]
            : [
                colors.chromeRimHighlight,
                colors.chromeRim,
                colors.chromeRim,
                colors.chromeRimShadow,
              ],
      ).createShader(body);
    canvas.drawRRect(outer, iron);

    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = hairline || disabled
          ? 1.0
          : math.max(1.2, rimWidth * 0.42)
      ..color = hairline || disabled ? colors.slotEmpty : colors.outline;
    canvas.drawRRect(outer.deflate(border.strokeWidth / 2), border);

    // A hairline edge is allowed to be as thin as it was asked for. The 2.5
    // floor is there so an iron rim still reads as metal.
    final floor = hairline ? 1.2 : 2.5;
    final inset = math.min(
      math.max(floor, rimWidth),
      math.max(floor, body.shortestSide * 0.18),
    );
    final faceRect = body.deflate(inset);
    if (faceRect.width <= 0 || faceRect.height <= 0) {
      return;
    }
    final faceRadius = math.max(3.0, outerRadius - inset);
    final face = RRect.fromRectAndRadius(faceRect, Radius.circular(faceRadius));

    // How much the face is allowed to shade across itself.
    //
    // A small key does catch light across its width. A panel five times as wide
    // under the same light is very nearly uniform, and a sweep drawn across it
    // anyway is the smear the owner keeps calling dirt.
    //
    // Measured on the longest side, not the shortest. The sweep runs corner to
    // corner, so what matters is how far it has to travel -- and the shortest
    // side called a 350 by 64 level card "small" and gave it the full sweep
    // across its whole width, which is exactly where the complaint came back.
    //
    // The blue key's sweep runs top to bottom rather than corner to corner, so
    // the distance that matters for it is the height. Same rule, applied to the
    // direction each face actually uses.
    final travel = _verticalFace
        ? faceRect.height
        : math.max(faceRect.width, faceRect.height);
    final lit = (1 - (travel - 40) / 260).clamp(0.12, 1.0);
    // The stops are taken from the colours rather than from the tone: the
    // disabled face is flat and four stops long whatever the tone is, and a
    // three-stop vertical sweep against it threw on every paint.
    final faceColors = _faceColors(lit);
    final facePaint = Paint()
      ..shader = LinearGradient(
        begin: _verticalFace ? Alignment.topCenter : Alignment.topLeft,
        end: _verticalFace ? Alignment.bottomCenter : Alignment.bottomRight,
        stops: faceColors.length == 3
            ? const [0.0, 0.55, 1.0]
            : const [0.0, 0.38, 0.76, 1.0],
        colors: faceColors,
      ).createShader(faceRect);
    canvas.drawRRect(face, facePaint);

    canvas.save();
    canvas.clipRRect(face);
    // Not the shell: grain across a 340 by 500 panel competes with everything
    // placed on it.
    if (tone == CourierSurfaceTone.maple ||
        tone == CourierSurfaceTone.recessed ||
        tone == CourierSurfaceTone.command) {
      _drawMaple(canvas, faceRect);
    }
    // Nothing else goes over the face. There used to be a second corner-to-
    // corner sweep here -- white fading out, then into shadow -- on top of the
    // face's own diagonal gradient: two copies of one light source, on every
    // surface at every size. Across a 90 px button that is what a cylinder
    // does, not a flat maple face, and once the disabled face went flat it was
    // the only gradient left on it, so it read as a gradient laid over the
    // button rather than as the button. The face gradient carries the light and
    // the edge catches say which way it comes from; a third layer only widened
    // the range until every control looked lit by its own private sun.
    canvas.restore();

    final faceBorder = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = selected ? 1.8 : math.max(0.8, rimWidth * 0.22)
      ..color = selected
          ? colors.accent
          : hairline || disabled
          // A hairline is the whole edge; a second line just inside it would be
          // a double border on something that is trying not to be one.
          ? const Color(0x00000000)
          : colors.outline.withValues(alpha: 0.72);
    canvas.drawRRect(face, faceBorder);

    // Not on the painted key. Its marks are two highlight squiggles at fixed
    // fractions of the width and two dark ticks past centre -- readable as wear
    // on a small maple button, and on the run bar's wide blue one just smudges
    // sitting left of centre for no reason the eye can name.
    if (!_painted) {
      if (_verticalFace) {
        // A crisp line just inside the top edge. It is what makes the key read as
        // a made object rather than a coloured rectangle, and it is a line rather
        // than a gradient so it cannot smear.
        canvas
          ..save()
          ..clipRRect(face)
          ..drawLine(
            Offset(faceRect.left + 6, faceRect.top + 1.4),
            Offset(faceRect.right - 6, faceRect.top + 1.4),
            Paint()
              ..strokeWidth = 1.6
              ..strokeCap = StrokeCap.round
              ..color = Colors.white.withValues(alpha: 0.34),
          )
          ..restore();
      }
      _drawEdgeCatches(canvas, body, faceRect);
    }
    if (fasteners && body.width >= 120 && body.height >= 48) {
      _drawFasteners(canvas, body, outerRadius, inset);
    }
  }

  /// Whether the face is lit from directly above rather than from the
  /// upper-left corner.
  ///
  /// The blue key only. Everything else here is lit from the top-left and a
  /// diagonal sweep suits it; on one key four times wider than it is tall, that
  /// diagonal is the lopsided fade the owner called untidy.
  bool get _verticalFace => tone == CourierSurfaceTone.accent;

  /// Painted rather than milled: no grain and no wear marks.
  ///
  /// It is still lit. The flat face this used to imply was right only while the
  /// console around it was a busy panel -- against a quiet shell the gradient
  /// is what makes the key read as a raised, lit object, which is the owner's
  /// reading and the accepted V02 sheet's. The wear marks do not come back:
  /// they were two squiggles and two ticks at fixed fractions of the width, and
  /// on a key this wide they were smudges either side of centre.
  bool get _painted => tone == CourierSurfaceTone.accent;

  /// A quiet panel's wash, resolved against maple.
  static Color _shellFace(CourierColors colors) =>
      Color.alphaBlend(CourierQuietPanel.wash, colors.chromeFace);

  List<Color> _faceColors(double lit) {
    if (disabled) {
      // An empty command slot, which is this app's own way of saying "nothing
      // here right now". The stage colour that was here before is darker than
      // the console it sits on, so a switched-off key was heavier than its own
      // background -- and heavy plus colourless is the thing the owner keeps
      // reading as dirt.
      //
      // Same fill and, below, the same tan edge as an empty slot, so an
      // inactive key is a shape holding its place rather than a different
      // material.
      return [
        colors.chromeFaceHighlight,
        colors.chromeFaceHighlight,
        colors.chromeFaceHighlight,
        colors.chromeFaceHighlight,
      ];
    }
    return switch (tone) {
      // Top to bottom, gently, with a light line under the top edge drawn
      // separately. The corner-to-corner sweep it replaces spent most of its
      // travel going sideways on a key four times wider than it is tall: one
      // corner lightened, the other darkened, and no single light readable
      // behind them. Chosen from the ten on the sheet.
      CourierSurfaceTone.accent => [
        Color.lerp(colors.accent, Colors.white, 0.12 * lit)!,
        colors.accent,
        Color.lerp(colors.accent, colors.accentShadow, 0.40 * lit)!,
      ],
      CourierSurfaceTone.success => [
        Color.lerp(colors.successSurface, Colors.white, 0.3)!,
        colors.successSurface,
        Color.lerp(colors.successSurface, colors.success, 0.12)!,
        Color.lerp(colors.successSurface, colors.success, 0.28)!,
      ],
      // Built from the red itself, the way the accent face is built from the
      // blue. It used to be built from dangerSurface, a pale pink, so the one
      // slot that says "your program stopped here" was the palest thing on the
      // strip while the running slot was full-strength blue.
      CourierSurfaceTone.danger => [
        Color.lerp(colors.danger, Colors.white, 0.28)!,
        colors.danger,
        colors.danger,
        colors.dangerShadow,
      ],
      CourierSurfaceTone.recessed => [
        colors.chromeFace,
        colors.chromeFace,
        Color.lerp(colors.chromeFace, colors.chromeFaceShade, 0.28 * lit)!,
        Color.lerp(colors.chromeFace, colors.chromeFaceShade, lit)!,
      ],
      CourierSurfaceTone.command => [
        Color.lerp(colors.commandFace, colors.commandFaceHighlight, lit)!,
        colors.commandFace,
        colors.commandFace,
        Color.lerp(colors.commandFace, colors.commandFaceShade, lit)!,
      ],
      // Computed rather than picked, so it cannot drift: it is the wash a
      // quiet panel puts over maple, which is what the strips under MAIN and P1
      // are made of. A shell that is a different colour from the things resting
      // on it reads as two materials.
      CourierSurfaceTone.shell => [
        _shellFace(colors),
        _shellFace(colors),
        _shellFace(colors),
        _shellFace(colors),
      ],
      CourierSurfaceTone.maple => [
        Color.lerp(colors.chromeFace, colors.chromeFaceHighlight, lit)!,
        colors.chromeFace,
        colors.chromeFace,
        Color.lerp(colors.chromeFace, colors.chromeFaceShade, lit)!,
      ],
    };
  }

  /// The spacing of one grain line to the next, in logical pixels.
  ///
  /// A constant, and that is the point. Everything about the figure is measured
  /// from it: line weight, the drift, the pale ray, the pores. The first
  /// attempt scaled all of that by the surface's own height, which is right for
  /// a 68 dp key and absurd for the console -- 500 dp tall, so its "grain" came
  /// out as seven-pixel dashes the size of the command buttons. Wood is the
  /// same wood on a big panel and a small one; that is what makes it a
  /// material rather than a decoration.
  ///
  /// The value is the study's: eighteen lines across the 68 dp sample the owner
  /// chose from.
  static const _grainPitch = 3.4;

  /// Sawn maple.
  ///
  /// Chosen from the twelve-variant sheet in `tool/wood_study.dart` at detail
  /// 1.00 and contrast 0.55. What it replaces was three to six wide waves, all
  /// the same weight and the same alpha, evenly spaced -- which is exactly why
  /// it read as ruled lines rather than as timber. Real figure is mostly fine
  /// boundaries with a few strong ones, spaced unevenly, and it drifts across a
  /// board instead of undulating down it.
  ///
  /// Four things carry that:
  ///
  /// - **Weight classes.** Roughly one line in four is a latewood boundary,
  ///   darker and heavier; the rest are the fine ones between. That ratio is
  ///   what stops a panel reading as ruled paper.
  /// - **Uneven spacing.** Each line is jittered off its slot, so the grain
  ///   bunches and opens the way a board does.
  /// - **Pores**, short ticks along the strong boundaries, which is where they
  ///   are in the wood.
  /// - **One pale ray** across the grain. Timber is not only darker lines on a
  ///   flat ground; some of it is lighter than the ground.
  ///
  /// [quiet] no longer thins it. The sheet showed a panel and a key under the
  /// same treatment and the owner chose against both, so there is one maple
  /// here rather than two.
  void _drawMaple(Canvas canvas, Rect rect) {
    final fade = disabled ? 0.34 : 1.0;
    final random = _Lcg(seed * 7919 + 13);

    // One ray per board's worth of height, at a fixed width.
    final rays = math.max(1, (rect.height / _grainPitch / 18).round());
    for (var r = 0; r < rays; r++) {
      final rayY =
          rect.top + rect.height * ((r + 0.28 + random.next() * 0.44) / rays);
      canvas.drawPath(
        Path()
          ..moveTo(rect.left - 4, rayY)
          ..quadraticBezierTo(
            rect.center.dx,
            rayY - _grainPitch * 1.2,
            rect.right + 4,
            rayY + _grainPitch * 0.6,
          ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _grainPitch * 3.2
          ..color = colors.chromeCatch.withValues(alpha: 0.10 * fade),
      );
    }

    final lines = math.max(3, (rect.height * 0.92 / _grainPitch).round());
    var slot = rect.top + _grainPitch * 0.5;
    for (var i = 0; i < lines; i++) {
      final at = slot + (random.next() - 0.5) * _grainPitch * 0.8;
      slot += _grainPitch;
      if (at < rect.top || at > rect.bottom) {
        continue;
      }

      final strong = random.next() < 0.26;
      final alpha = strong
          ? 0.115 * fade
          : (0.026 + random.next() * 0.038) * fade;
      final width = strong ? _grainPitch * 0.41 : _grainPitch * 0.18;

      // Shallow: a board's figure drifts across it rather than undulating.
      final rise = _grainPitch * (0.16 + random.next() * 0.44);
      final sign = random.next() < 0.5 ? -1.0 : 1.0;
      canvas.drawPath(
        Path()
          ..moveTo(rect.left - 4, at)
          ..cubicTo(
            rect.left + rect.width * 0.28,
            at + rise * sign,
            rect.left + rect.width * 0.46,
            at - rise * sign,
            rect.left + rect.width * 0.62,
            at + rise * 0.3 * sign,
          )
          ..cubicTo(
            rect.left + rect.width * 0.78,
            at + rise * sign,
            rect.left + rect.width * 0.9,
            at - rise * 0.6 * sign,
            rect.right + 4,
            at,
          ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width
          ..color = colors.chromeGrain.withValues(alpha: alpha),
      );

      if (!strong) {
        continue;
      }
      final pore = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width * 0.9
        ..color = colors.chromeGrain.withValues(alpha: 0.17 * fade);
      // Along the boundary, at the same density however wide the panel is.
      final pores = math.max(2, (rect.width / 42).round());
      for (var p = 0; p < pores; p++) {
        final x = rect.left + rect.width * random.next();
        final length = _grainPitch * (0.8 + random.next() * 2.6);
        canvas.drawLine(
          Offset(x, at + (random.next() - 0.5) * width),
          Offset(x + length, at + (random.next() - 0.5) * width),
          pore,
        );
      }
    }
  }

  /// Whether there is a milled edge here for light to catch on at all.
  ///
  /// A hairline edge is one drawn line, and a switched-off control is flat by
  /// the same choice. Wear marks on either are marks lying on nothing: the
  /// owner read the two short lines left on the console's top border as
  /// leftovers, which is exactly what they were — the console used to be a
  /// band of iron and they were how it caught the light.
  bool get _milled => !hairline && !disabled;

  /// Whether that edge is iron.
  ///
  /// The command key's is painted orange along with its face. Iron wear marks
  /// belong to iron: a grey-olive catch and two near-black ticks laid over a
  /// warm painted rim are not light on metal, they are grey smudges on a
  /// coloured button — which is what the owner read them as.
  bool get _ironRim => _milled && tone != CourierSurfaceTone.command;

  void _drawEdgeCatches(Canvas canvas, Rect body, Rect face) {
    if (!_milled) {
      return;
    }
    if (_ironRim) {
      _drawIronCatch(canvas, body);
    }
    // The face catch stays on the painted key: cream over amber is the light
    // it is lit by, not a mark laid on top of it.
    _drawFaceCatch(canvas, face);
    if (_ironRim) {
      _drawWear(canvas, body);
    }
  }

  void _drawIronCatch(Canvas canvas, Rect body) {
    final ironCatch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(0.7, math.min(1.4, body.height / 48))
      ..color = colors.chromeRimHighlight.withValues(
        alpha: disabled
            ? 0.16
            : pressed
            ? 0.28
            : 0.72,
      );
    final top = Path()
      ..moveTo(body.left + body.width * 0.08, body.top + 2.2)
      ..cubicTo(
        body.left + body.width * 0.19,
        body.top + 1.7,
        body.left + body.width * 0.29,
        body.top + 2.8,
        body.left + body.width * 0.40,
        body.top + 2.15,
      );
    canvas.drawPath(top, ironCatch);
  }

  void _drawFaceCatch(Canvas canvas, Rect face) {
    final faceCatch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(0.65, math.min(1.25, face.height / 44))
      ..color = colors.chromeCatch.withValues(
        alpha: disabled
            ? 0.12
            : pressed
            ? 0.22
            : quiet
            ? 0.38
            : 0.58,
      );
    final faceTop = Path()
      ..moveTo(face.left + face.width * 0.06, face.top + 1.1)
      ..cubicTo(
        face.left + face.width * 0.18,
        face.top + 0.5,
        face.left + face.width * 0.31,
        face.top + 1.7,
        face.left + face.width * 0.45,
        face.top + 1.0,
      );
    canvas.drawPath(faceTop, faceCatch);
  }

  void _drawWear(Canvas canvas, Rect body) {
    final wear = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(0.6, math.min(1.0, body.height / 58))
      ..color = colors.chromeRimShadow.withValues(
        alpha: disabled
            ? 0.08
            : quiet
            ? 0.22
            : 0.42,
      );
    canvas.drawLine(
      Offset(body.left + body.width * 0.58, body.top + 2.3),
      Offset(body.left + body.width * 0.66, body.top + 2.1),
      wear,
    );
    canvas.drawLine(
      Offset(body.left + body.width * 0.72, body.bottom - 2.1),
      Offset(body.left + body.width * 0.79, body.bottom - 2.0),
      wear,
    );
  }

  void _drawFasteners(Canvas canvas, Rect body, double corner, double inset) {
    final centres = CourierMaterialSurface.fastenerCentres(body, corner, inset);
    // Slots stay at four different angles. A screw is driven until it is tight,
    // not until it is straight, and four parallel slots read as a decal.
    const angles = [0.22, -0.48, 1.04, -0.82];
    for (var i = 0; i < centres.length; i++) {
      _drawScrew(
        canvas,
        centres[i],
        CourierMaterialSurface.fastenerHead,
        angles[i],
      );
    }
  }

  void _drawScrew(Canvas canvas, Offset center, double radius, double angle) {
    canvas.drawCircle(
      center.translate(0.8, 1.2),
      radius * 1.06,
      Paint()..color = colors.chromeRimShadow.withValues(alpha: 0.44),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.38, -0.42),
          radius: 0.82,
          colors: [
            colors.chromeCatch,
            colors.shadowHard,
            colors.chromeRimShadow,
          ],
          stops: const [0, 0.38, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = colors.outline,
    );
    final direction = Offset(math.cos(angle), math.sin(angle));
    canvas.drawLine(
      center - direction * radius * 0.58,
      center + direction * radius * 0.58,
      Paint()
        ..strokeWidth = math.max(0.8, radius * 0.22)
        ..strokeCap = StrokeCap.round
        ..color = colors.outline,
    );
  }

  @override
  bool shouldRepaint(_CourierMaterialPainter oldDelegate) {
    return oldDelegate.colors != colors ||
        oldDelegate.tone != tone ||
        oldDelegate.radius != radius ||
        oldDelegate.rimWidth != rimWidth ||
        oldDelegate.quiet != quiet ||
        oldDelegate.selected != selected ||
        oldDelegate.disabled != disabled ||
        oldDelegate.pressed != pressed ||
        oldDelegate.hovered != hovered ||
        oldDelegate.hairline != hairline ||
        oldDelegate.fasteners != fasteners ||
        oldDelegate.drawShadow != drawShadow ||
        oldDelegate.shadowDepth != shadowDepth ||
        oldDelegate.seed != seed;
  }
}
