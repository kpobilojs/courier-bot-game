import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Named regions of the accepted generated material atlas.
enum BoardMaterialSprite { ice, conveyor, wall, parcel, paper, steel, balloon }

/// The turntable's two layers: the square plate, and the disc that turns in it.
///
/// [base] is the plate, which never moves. It has a disc drawn into it, and the
/// loose disc covers that one completely at every quarter. [left] and [right]
/// are the loose disc, one drawing per turn sense, transparent outside the
/// circle; a plate draws [base] and then the disc for its own sense.
///
/// One disc per sense rather than four pre-lit angles per sense. Turning a
/// drawing turns its light with it, and pre-lit states avoid that -- but they
/// cost eight drawings and forbid any in-between angle, so the plate could
/// only ever snap. The owner chose the trade: one drawing, rotated, and the
/// light goes round with it.
enum BoardTurntableSprite { base, left, right }

/// A decoded atlas image and the source rectangle of one isolated sprite.
class BoardSpriteRegion {
  const BoardSpriteRegion(this.image, this.source);

  final ui.Image image;
  final ui.Rect source;
}

/// The board's raster art, loaded once and held for the life of the process.
///
/// Authored images own material texture; the painter owns scalable geometry,
/// state and animation. Keeping that split here prevents a later visual pass
/// from baking board-specific joins or frame pieces into reusable cells.
///
/// Every lookup returns null until the matching file exists, and the painter
/// falls back to drawing the cell itself. A half-finished art set therefore
/// degrades one cell type at a time instead of shipping a blank board — which
/// matters while an art group is being integrated or if decoding fails.
class BoardSprites {
  const BoardSprites._(this._images);

  final Map<String, ui.Image> _images;

  static const empty = BoardSprites._({});
  static const _materialAtlas = 'assets/art/props/material-atlas.png';
  static const _compactMaterialAtlas =
      'assets/art/props/material-atlas-compact.png';
  static const _materialMipAtlas = 'assets/art/props/material-mips.png';
  static const _turntableAtlas = 'assets/art/props/turntable-atlas.png';
  static const _turntableMipAtlas = 'assets/art/props/turntable-mips.png';
  static const _dockMipAtlas = 'assets/art/props/dock-mips.png';
  static const _paperFlatMipAtlas = 'assets/art/props/paper-flat-mips.png';
  static const _robotMipAtlas = 'assets/art/robot/robot-mips.png';
  static const _robotDamagedMipAtlas =
      'assets/art/robot/robot-damaged-mips.png';
  static const _materialMipSizes = <int>[24, 32, 48, 64, 96, 128];
  static const _turntableMipSizes = <int>[24, 32, 48, 64, 96, 128];
  static const _dockMipSizes = <int>[48, 64, 96, 128, 192, 256];
  static const _paperFlatMipSizes = <int>[24, 32, 48, 64, 96, 128];
  static const _robotMipSizes = <int>[48, 64, 96, 128, 192, 256];

  /// Concrete assets the current build ships. `docs/art/BREAKDOWN.md` may list
  /// future groups, but a path enters this manifest only with its integration.
  /// Missing files are not an error because every material has a fallback.
  static const _manifest = <String>[
    'assets/art/bg/paper-1.png',
    'assets/art/bg/paper-2.png',
    'assets/art/floor/floor-1.png',
    'assets/art/floor/floor-2.png',
    'assets/art/floor/floor-3.png',
    'assets/art/floor/floor-4.png',
    'assets/art/floor/floor-5.png',
    'assets/art/floor/floor-6.png',
    _materialAtlas,
    _compactMaterialAtlas,
    _materialMipAtlas,
    _turntableAtlas,
    _turntableMipAtlas,
    _dockMipAtlas,
    _paperFlatMipAtlas,
    _robotMipAtlas,
    _robotDamagedMipAtlas,
  ];

  static BoardSprites? _loaded;

  /// Whatever [load] has already produced, or null if it has not finished.
  ///
  /// Lets a widget show the art on its first frame instead of after one
  /// rebuild: the decode happens once per process, so everything built after
  /// it should not repaint to catch up.
  static BoardSprites? get cached => _loaded;

  /// Loads whatever is present. Safe to call more than once; the first result
  /// is kept, so a rebuild does not re-decode.
  static Future<BoardSprites> load({AssetBundle? bundle}) async {
    final cached = _loaded;
    if (cached != null) return cached;
    final source = bundle ?? rootBundle;
    final images = <String, ui.Image>{};
    for (final path in _manifest) {
      try {
        final data = await source.load(path);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        images[path] = (await codec.getNextFrame()).image;
      } on Object {
        // Absent or undecodable: the painter draws that cell itself. This is
        // the normal state while the set is being drawn, not a failure.
        continue;
      }
    }
    return _loaded = BoardSprites._(images);
  }

  /// One of the floor tiles, chosen by the caller, or null if that file has
  /// not been drawn yet.
  ///
  /// The caller picks the index, not this class: the choice has to be
  /// deterministic in the cell's coordinates so that web and mobile lay the
  /// same floor, and that arithmetic belongs next to the rest of the painter's
  /// determinism rather than hidden behind a loader.
  ui.Image? floor(int index) => _pick('assets/art/floor/', index);

  bool get hasFloor => floor(0) != null;

  /// One of the paper sheets the whole screen sits on, or null before they are
  /// drawn. Same contract as [floor]: the caller owns the choice, because it
  /// has to be deterministic in the tile's position.
  ui.Image? paper(int index) => _pick('assets/art/bg/', index);

  bool get hasPaper => paper(0) != null;

  /// Returns an accepted generated prop without splitting either atlas into
  /// derivative files. Detailed source bounds exclude the authored gutters;
  /// compact regions use a regular four-column grid.
  BoardSpriteRegion? material(
    BoardMaterialSprite sprite, {
    bool compact = false,
  }) {
    final image = _images[compact ? _compactMaterialAtlas : _materialAtlas];
    if (image == null) return null;
    if (compact) {
      final source = switch (sprite) {
        BoardMaterialSprite.ice => const ui.Rect.fromLTWH(9, 4, 237, 248),
        BoardMaterialSprite.conveyor => const ui.Rect.fromLTWH(
          265,
          4,
          238,
          248,
        ),
        BoardMaterialSprite.wall => const ui.Rect.fromLTWH(521, 4, 238, 248),
        BoardMaterialSprite.parcel => const ui.Rect.fromLTWH(778, 4, 236, 248),
        BoardMaterialSprite.paper => const ui.Rect.fromLTWH(5, 260, 245, 248),
        BoardMaterialSprite.steel => const ui.Rect.fromLTWH(260, 279, 248, 210),
        BoardMaterialSprite.balloon => const ui.Rect.fromLTWH(
          560,
          260,
          160,
          248,
        ),
      };
      return BoardSpriteRegion(image, source);
    }
    final reference = switch (sprite) {
      BoardMaterialSprite.ice => const ui.Rect.fromLTWH(39, 285, 274, 294),
      BoardMaterialSprite.conveyor => const ui.Rect.fromLTWH(
        332,
        286,
        287,
        292,
      ),
      BoardMaterialSprite.wall => const ui.Rect.fromLTWH(640, 286, 278, 291),
      BoardMaterialSprite.parcel => const ui.Rect.fromLTWH(951, 291, 264, 285),
      BoardMaterialSprite.paper => const ui.Rect.fromLTWH(50, 671, 237, 241),
      BoardMaterialSprite.steel => const ui.Rect.fromLTWH(335, 685, 291, 239),
      BoardMaterialSprite.balloon => const ui.Rect.fromLTWH(686, 641, 201, 338),
    };
    const authoredSide = 1254.0;
    final scaleX = image.width / authoredSide;
    final scaleY = image.height / authoredSide;
    return BoardSpriteRegion(
      image,
      ui.Rect.fromLTRB(
        reference.left * scaleX,
        reference.top * scaleY,
        reference.right * scaleX,
        reference.bottom * scaleY,
      ),
    );
  }

  /// A prefiltered source close to the final physical-pixel footprint.
  ///
  /// Ice, parcel, paper and steel have particularly strong edges. Repeatedly
  /// shrinking one large painting made those edges shimmer as their sampling
  /// phase changed; the ice border also lost its blue at phone size. These four
  /// real mip levels keep the runtime scale close to 1:1 instead. The remaining
  /// materials continue to use the detailed/compact pair.
  BoardSpriteRegion? materialMip(
    BoardMaterialSprite sprite, {
    required double physicalSize,
  }) {
    final image = _images[_materialMipAtlas];
    if (image == null || physicalSize > _materialMipSizes.last) return null;
    final row = switch (sprite) {
      BoardMaterialSprite.parcel => 0,
      BoardMaterialSprite.paper => 1,
      BoardMaterialSprite.steel => 2,
      BoardMaterialSprite.ice => 3,
      BoardMaterialSprite.conveyor ||
      BoardMaterialSprite.wall ||
      BoardMaterialSprite.balloon => null,
    };
    if (row == null) return null;
    final mip = _firstMipAtLeast(_materialMipSizes, physicalSize);
    final column = _materialMipSizes.indexOf(mip);
    const cell = 144;
    final width = sprite == BoardMaterialSprite.steel
        ? switch (mip) {
            24 => 28,
            32 => 38,
            48 => 57,
            64 => 76,
            96 => 113,
            _ => 151,
          }
        : mip;
    final left = column * cell + (cell - width) ~/ 2;
    final top = row * cell + (cell - mip) ~/ 2;
    return BoardSpriteRegion(
      image,
      ui.Rect.fromLTWH(
        left.toDouble(),
        top.toDouble(),
        width.toDouble(),
        mip.toDouble(),
      ),
    );
  }

  /// One layer of the fixed-plate, turning-disc turntable.
  ///
  /// The detailed atlas is one row of three 512 px cells, in the order of
  /// [BoardTurntableSprite]. Its mip atlas has one row per layer and six 144 px
  /// cells per row. The painter draws the base and then the disc into the same
  /// destination rectangle, the disc turned about the cell centre by whole
  /// quarters; the disc's transparent corners show the stationary base.
  BoardSpriteRegion? turntable(
    BoardTurntableSprite sprite, {
    required double physicalSize,
  }) {
    if (physicalSize <= _turntableMipSizes.last) {
      final mipImage = _images[_turntableMipAtlas];
      if (mipImage != null) {
        final mip = _firstMipAtLeast(_turntableMipSizes, physicalSize);
        final column = _turntableMipSizes.indexOf(mip);
        const cell = 144;
        final left = column * cell + (cell - mip) ~/ 2;
        final top = sprite.index * cell + (cell - mip) ~/ 2;
        return BoardSpriteRegion(
          mipImage,
          ui.Rect.fromLTWH(
            left.toDouble(),
            top.toDouble(),
            mip.toDouble(),
            mip.toDouble(),
          ),
        );
      }
    }

    final image = _images[_turntableAtlas];
    if (image == null) return null;
    // One row, one column per sprite.
    const cell = 512.0;
    return BoardSpriteRegion(
      image,
      ui.Rect.fromLTWH(sprite.index * cell, 0, cell, cell),
    );
  }

  /// The selected unloading dock, including its static double chevron.
  ///
  /// It is a complete raster object rather than another material-atlas cell:
  /// the rubber stops and threshold need larger 48–256 px tiers, while the
  /// delivery pulse and success badge remain dynamic painter overlays.
  BoardSpriteRegion? dock({required double physicalSize}) {
    final image = _images[_dockMipAtlas];
    if (image == null) return null;
    final mip = _firstMipAtLeast(_dockMipSizes, physicalSize);
    final column = _dockMipSizes.indexOf(mip);
    const cell = 288;
    final left = column * cell + (cell - mip) ~/ 2;
    final top = (cell - mip) ~/ 2;
    return BoardSpriteRegion(
      image,
      ui.Rect.fromLTWH(
        left.toDouble(),
        top.toDouble(),
        mip.toDouble(),
        mip.toDouble(),
      ),
    );
  }

  /// The selected flat paper state after the robot has driven over the ball.
  BoardSpriteRegion? flattenedPaper({required double physicalSize}) {
    final image = _images[_paperFlatMipAtlas];
    if (image == null) return null;
    final mip = _firstMipAtLeast(_paperFlatMipSizes, physicalSize);
    final column = _paperFlatMipSizes.indexOf(mip);
    const cell = 144;
    final left = column * cell + (cell - mip) ~/ 2;
    final top = (cell - mip) ~/ 2;
    return BoardSpriteRegion(
      image,
      ui.Rect.fromLTWH(
        left.toDouble(),
        top.toDouble(),
        mip.toDouble(),
        mip.toDouble(),
      ),
    );
  }

  /// Raster robot facing north. Every visible part is baked in the same local
  /// coordinate system so the painter can rotate the entire machine together.
  BoardSpriteRegion? robot({required double physicalWidth}) {
    return _robotMip(_robotMipAtlas, physicalWidth);
  }

  /// The same complete robot after a blocked forward command: its front panel
  /// is lightly dented, its bumper is straight, and concrete dust mutes the
  /// blue enamel without hiding the cobalt inner rim.
  BoardSpriteRegion? damagedRobot({required double physicalWidth}) {
    return _robotMip(_robotDamagedMipAtlas, physicalWidth);
  }

  BoardSpriteRegion? _robotMip(String atlas, double physicalWidth) {
    final image = _images[atlas];
    if (image == null) return null;
    final mip = _firstMipAtLeast(_robotMipSizes, physicalWidth);
    final column = _robotMipSizes.indexOf(mip);
    const cell = 288;
    final height = switch (mip) {
      48 => 49,
      64 => 65,
      96 => 98,
      128 => 131,
      192 => 196,
      _ => 261,
    };
    final left = column * cell + (cell - mip) ~/ 2;
    final top = (cell - height) ~/ 2;
    return BoardSpriteRegion(
      image,
      ui.Rect.fromLTWH(
        left.toDouble(),
        top.toDouble(),
        mip.toDouble(),
        height.toDouble(),
      ),
    );
  }

  static int _firstMipAtLeast(List<int> sizes, double physicalSize) {
    for (final size in sizes) {
      if (size >= physicalSize) return size;
    }
    return sizes.last;
  }

  bool get hasMaterials => _images[_materialAtlas] != null;

  bool get hasCompactMaterials => _images[_compactMaterialAtlas] != null;

  bool get hasMaterialMips => _images[_materialMipAtlas] != null;

  bool get hasTurntables =>
      _images[_turntableAtlas] != null || _images[_turntableMipAtlas] != null;

  bool get hasDock => _images[_dockMipAtlas] != null;

  bool get hasFlattenedPaper => _images[_paperFlatMipAtlas] != null;

  bool get hasRobot => _images[_robotMipAtlas] != null;

  bool get hasDamagedRobot => _images[_robotDamagedMipAtlas] != null;

  ui.Image? _pick(String prefix, int index) {
    if (_images.isEmpty) return null;
    final available = <ui.Image>[
      for (final path in _manifest)
        if (path.startsWith(prefix) && _images[path] != null) _images[path]!,
    ];
    if (available.isEmpty) return null;
    return available[index % available.length];
  }

  /// Test seam: lets a test install decoded images without a bundle.
  @visibleForTesting
  static BoardSprites forTest(Map<String, ui.Image> images) =>
      BoardSprites._(images);
}
