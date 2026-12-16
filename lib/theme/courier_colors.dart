import 'package:flutter/material.dart';

import '../game/presentation/board_painter.dart';

/// Semantic colours for Courier Bot.
///
/// Every colour the game uses is named for its meaning rather than its hue, so
/// a re-skin is a change in one file. Meanings that matter for play are always
/// carried by shape or text as well; colour alone never encodes a rule.
///
/// The game ships one theme (D-017). Alternative palettes are a recorded
/// post-launch idea, not a shipped feature — see `docs/PRODUCT.md`.
@immutable
class CourierColors extends ThemeExtension<CourierColors> {
  const CourierColors({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.stage,
    required this.outline,
    required this.shadowHard,
    required this.chromeRimHighlight,
    required this.chromeRim,
    required this.chromeRimShadow,
    required this.chromeFaceHighlight,
    required this.chromeFace,
    required this.chromeFaceShade,
    required this.commandFaceHighlight,
    required this.commandFace,
    required this.commandFaceShade,
    required this.commandRimHighlight,
    required this.commandRim,
    required this.commandRimShadow,
    required this.commandHover,
    required this.commandRimLit,
    required this.chromeGrain,
    required this.chromeCatch,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.onAccent,
    required this.accentSurface,
    required this.accentShadow,
    required this.parcelAccent,
    required this.dockAccent,
    required this.success,
    required this.successSurface,
    required this.danger,
    required this.dangerShadow,
    required this.dangerSurface,
    required this.slotEmpty,
    required this.board,
  });

  final Brightness brightness;

  /// Page background behind every screen, and the colour the paper sheets are
  /// drawn on top of. Measured off the reference over the 1046 clean 32 px
  /// blocks that contain no drawn object; the earlier `#F6E7C6` was 23 levels
  /// too blue, so the app's paper read paler and cooler than the picture's.
  final Color background;

  /// Cards, panels and the console.
  final Color surface;

  /// Raised controls: command buttons, filled instruction slots.
  final Color surfaceMuted;

  /// Reserved for a recessed play area. Kept so a future layout can use it.
  final Color stage;

  /// The ink line. Everything the player can touch is outlined in it.
  final Color outline;

  /// The solid drop under a raised control, which is what makes it look
  /// stuck on rather than floating.
  final Color shadowHard;

  /// V02 structural iron and maple. These tokens are intentionally separate
  /// from board colours: the board and the chrome share one light, but not one
  /// material (D-043).
  final Color chromeRimHighlight;
  final Color chromeRim;
  final Color chromeRimShadow;
  final Color chromeFaceHighlight;
  final Color chromeFace;
  final Color chromeFaceShade;

  /// The command keys, face and rim.
  ///
  /// Chosen from `tool/wood_study.dart`'s key-tone sheet: the owner picked the
  /// orange. It is the one place on this screen where a control is not made of
  /// maple, so the rim moves with the face -- an orange key inside the iron rim
  /// is a maple key that has been recoloured.
  final Color commandFaceHighlight;
  final Color commandFace;
  final Color commandFaceShade;
  final Color commandRimHighlight;
  final Color commandRim;
  final Color commandRimShadow;

  /// What lands on a command key under the cursor.
  ///
  /// A wash of hotter orange, so the key gets more saturated rather than
  /// darker. Material's default is `Colors.black.withOpacity(0.04)`, and a
  /// black veil on orange is not a quieter orange -- it is orange with soot on
  /// it, and it takes the label's contrast down with it. Measured against the
  /// label ink: resting 6.36:1, this 6.16:1, the black default 5.88:1.
  final Color commandHover;

  /// The top of the command rim's ramp when the key is under the cursor.
  ///
  /// One new colour, because the rest of the lit rim is the ramp it already
  /// has, shifted a step: the highlight becomes the body, the body becomes the
  /// shade, and this takes the highlight. The rim stays the same metal and is
  /// simply lit.
  final Color commandRimLit;
  final Color chromeGrain;
  final Color chromeCatch;

  final Color textPrimary;
  final Color textSecondary;

  /// Primary interactive colour, also used for the currently running step.
  final Color accent;
  final Color onAccent;
  final Color accentSurface;
  final Color accentShadow;

  /// Used when UI text or icons refer to the parcel or the dock, so the board
  /// and the surrounding chrome agree about what each thing is.
  final Color parcelAccent;
  final Color dockAccent;

  final Color success;
  final Color successSurface;
  final Color danger;

  /// The dark end of the danger face, as [accentShadow] is for [accent].
  /// Authored rather than derived: red lerped towards black goes brown, and a
  /// brown-bottomed red is the exact thing the console just stopped doing.
  final Color dangerShadow;
  final Color dangerSurface;

  /// Outline of an instruction slot that has not been filled yet.
  final Color slotEmpty;

  final BoardPalette board;

  static CourierColors of(BuildContext context) {
    return Theme.of(context).extension<CourierColors>() ?? standard;
  }

  /// The one shipped palette: a warm cel-animation set, ink outlines, two tone
  /// steps per object.
  static const standard = CourierColors(
    brightness: Brightness.light,
    background: Color(0xFFF6DEAF),
    surface: Color(0xFFFFF8E7),
    surfaceMuted: Color(0xFFF8D794),
    stage: Color(0xFFEAD5A7),
    outline: Color(0xFF3B2A1E),
    shadowHard: Color(0xFFC9A76F),
    chromeRimHighlight: Color(0xFF918E80),
    chromeRim: Color(0xFF45433C),
    chromeRimShadow: Color(0xFF181917),
    chromeFaceHighlight: Color(0xFFF8DEA4),
    chromeFace: Color(0xFFF0CB83),
    chromeFaceShade: Color(0xFFDDAA5E),
    commandFaceHighlight: Color(0xFFFBC77A),
    commandFace: Color(0xFFF0A02F),
    commandFaceShade: Color(0xFFD07A16),
    commandRimHighlight: Color(0xFFB9631A),
    commandRim: Color(0xFF7A3A0C),
    commandRimShadow: Color(0xFF401C03),
    commandHover: Color(0x4DFF8A00),
    commandRimLit: Color(0xFFE08A2E),
    chromeGrain: Color(0xFFB87937),
    chromeCatch: Color(0xFFFFEBC1),
    textPrimary: Color(0xFF3B2A1E),
    textSecondary: Color(0xFF876A4B),
    accent: Color(0xFF356CB6),
    onAccent: Color(0xFFFFF8E7),
    accentSurface: Color(0xFFDCEAF7),
    accentShadow: Color(0xFF234A82),
    parcelAccent: Color(0xFFAD6517),
    dockAccent: Color(0xFF247B69),
    success: Color(0xFF247B69),
    successSurface: Color(0xFFD7F0E6),
    danger: Color(0xFFC84534),
    dangerShadow: Color(0xFF8E2A1C),
    dangerSurface: Color(0xFFF9DED5),
    slotEmpty: Color(0xFFC5A976),
    board: BoardPalette(
      plate: Color(0xFFF1D99F),
      plateEdge: Color(0xFF3B2A1E),
      plateAccent: Color(0xFF5E5A55),
      plateHighlight: Color(0xFFFBE6B7),
      // Accepted floor reference, 2026-09-03. The raster tiles carry the
      // marble variation; these remain the fallback anchors.
      cell: Color(0xFFFCDEA7),
      cellAlt: Color(0xFFF8D38D),
      // The accepted two-pixel join is the same ink as the board frame.
      cellSeam: Color(0xFF3B2A1E),
      cellJoin: Color(0xFF3B2A1E),
      gridLine: Color(0xFFC2A36B),
      wallTop: Color(0xFFC87358),
      wallFront: Color(0xFF8C4638),
      wallEdge: Color(0xFF3B2A1E),
      wallMortar: Color(0xFF773D33),
      robotTop: Color(0xFF5C8FD0),
      robotFront: Color(0xFF315F9B),
      robotEdge: Color(0xFF30251E),
      robotTread: Color(0xFF42464A),
      robotBumper: Color(0xFFE45042),
      robotEye: Color(0xFFFFFBEE),
      parcel: Color(0xFFF0A33A),
      parcelEdge: Color(0xFFB96A18),
      parcelTape: Color(0xFFF8E5B8),
      dockFill: Color(0xFF85D5C6),
      dockEdge: Color(0xFF247B69),
      dockMark: Color(0xFF247B69),
      trail: Color(0xFFAA895D),
      blocked: Color(0xFFD84C35),
      success: Color(0xFF26936F),
      shadow: Color(0x3D3B2A1E),
      litterPaper: Color(0xFFFFF3D6),
      litterMetal: Color(0xFFC8D0D5),
      litterBrass: Color(0xFFB8893D),
      critter: Color(0xFF342820),
      iceFill: Color(0xFFCBE8F0),
      iceEdge: Color(0xFF629EB7),
      iceSheen: Color(0xFFF9FFFF),
      beltFill: Color(0xFF74675B),
      beltSlat: Color(0xFF554940),
      beltEdge: Color(0xFF342820),
      beltArrow: Color(0xFF8F8B86),
      balloon: Color(0xFFE76866),
      balloonShade: Color(0xFFBB4549),
      balloonSheen: Color(0xFFFFD6D0),
    ),
  );

  @override
  CourierColors copyWith() => this;

  @override
  CourierColors lerp(ThemeExtension<CourierColors>? other, double t) {
    if (other is! CourierColors) {
      return this;
    }
    return t < 0.5 ? this : other;
  }
}
