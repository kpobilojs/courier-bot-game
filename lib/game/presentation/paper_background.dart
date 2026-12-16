import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/courier_colors.dart';
import 'board_sprites.dart';

/// The sheet of paper the whole screen sits on.
///
/// The reference's ground is not a fill. Measured over the 1046 clean 32 px
/// blocks of `board-reference.png` that contain no drawn object, it carries a
/// standard deviation of 2.78 inside a block and 4.78 across the page, with the
/// energy at 30-100 px and no gradient or vignette anywhere. A flat
/// `ColoredBox` reproduces the colour and none of that.
///
/// Before the sheets are drawn this is exactly the flat fill it replaces, so
/// the app looks unchanged rather than broken while they are being made.
class PaperBackground extends StatefulWidget {
  const PaperBackground({required this.child, this.sprites, super.key});

  /// Supplied by a caller that already holds them, otherwise loaded here.
  /// [BoardSprites.load] caches for the life of the process, so a second
  /// caller costs a map lookup rather than a decode.
  final BoardSprites? sprites;
  final Widget child;

  /// How wide one sheet is drawn, in logical pixels.
  ///
  /// The sheets are 512 px square and the reference's cells are 191 px, so a
  /// sheet spans 2.68 of its cells. The scale was calibrated against a cell in
  /// the column, which caps at `ScreenLayout.maxCell` = 96: holding the
  /// reference's apparent texture scale puts one sheet at 2.68 x 96 = 257
  /// logical px. Rounded to 256, which also makes the checker pitch 512 --
  /// wider than any phone in the resolution survey, so a phone never shows the
  /// same sheet twice side by side. A board beside the column on a desktop has
  /// a ceiling of its own, `ScreenLayout.maxCellBeside` = 192 (D-070): its
  /// cells grow past 96 dp and the paper keeps this scale.
  ///
  /// This does upscale: 256 dp is 768 physical px at DPR 3 from a 512 px file,
  /// so 1.5x, and 1.75x at DPR 3.5. For the floor that would be unacceptable
  /// and 512 was chosen precisely to avoid it. Here the finest thing in the
  /// file is about one level of grain, and the blur an upscale adds is smaller
  /// than that, so it costs nothing that can be seen. Drawing smaller to reach
  /// 1:1 would put the checker pitch inside a phone's width, which can.
  static const sheet = 256.0;

  @override
  State<PaperBackground> createState() => _PaperBackgroundState();
}

class _PaperBackgroundState extends State<PaperBackground> {
  BoardSprites _loaded = BoardSprites.empty;

  @override
  void initState() {
    super.initState();
    if (widget.sprites != null) return;
    // Already decoded by an earlier screen: take it now rather than repainting
    // a frame later, which on a screen change reads as the paper flickering.
    _loaded = BoardSprites.cached ?? BoardSprites.empty;
    if (!_loaded.hasPaper) unawaited(_load());
  }

  Future<void> _load() async {
    final sprites = await BoardSprites.load();
    // Only rebuild for a change that shows: before the sheets exist this would
    // swap one flat fill for an identical flat fill.
    if (mounted && sprites.hasPaper) setState(() => _loaded = sprites);
  }

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    final sprites = widget.sprites ?? _loaded;
    if (!sprites.hasPaper) {
      return ColoredBox(color: colors.background, child: widget.child);
    }
    return CustomPaint(
      painter: _PaperPainter(sprites: sprites, ground: colors.background),
      isComplex: true,
      willChange: false,
      child: widget.child,
    );
  }
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter({required this.sprites, required this.ground});

  final BoardSprites sprites;
  final Color ground;

  @override
  void paint(Canvas canvas, Size size) {
    // Painted underneath rather than instead of: if a sheet is a pixel short of
    // its cell the seam shows the paper colour, not the window behind it.
    canvas.drawRect(Offset.zero & size, Paint()..color = ground);

    const step = PaperBackground.sheet;
    final paint = Paint()..filterQuality = FilterQuality.medium;
    final columns = (size.width / step).ceil();
    final rows = (size.height / step).ceil();
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        // A checker, not a hash. The two sheets are specified to sit within two
        // levels of each other, so which one lands where cannot be seen -- what
        // matters is only that the same sheet never abuts itself, and a checker
        // guarantees that where a hash merely makes it likely.
        final sprite = sprites.paper((row + column).isEven ? 0 : 1);
        if (sprite == null) continue;
        canvas.drawImageRect(
          sprite,
          Rect.fromLTWH(
            0,
            0,
            sprite.width.toDouble(),
            sprite.height.toDouble(),
          ),
          Rect.fromLTWH(column * step, row * step, step, step),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PaperPainter old) =>
      old.sprites != sprites || old.ground != ground;
}
