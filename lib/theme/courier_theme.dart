import 'package:flutter/material.dart';

import '../game/presentation/paper_background.dart';

import 'courier_colors.dart';
import 'script_fonts.dart';

/// Builds the Material theme from the semantic [CourierColors] tokens.
///
/// Screens read colours from [CourierColors]; this file only maps those tokens
/// onto the Material widgets the app reuses, so the two never disagree.
///
/// The game ships one theme (D-017). There is no dark variant: a warm cel
/// palette is not an inversion away from a dark one, it is a second painting,
/// and the project has not decided to pay for one.
abstract final class CourierTheme {
  static ThemeData build() => _build(CourierColors.standard);

  /// Retained so existing call sites keep working; both return the one theme.
  static ThemeData light() => build();

  /// The `MaterialApp.builder` this theme requires.
  ///
  /// Scaffolds are transparent here on purpose, so the paper sheets painted
  /// once behind them show through on every screen. The cost is that a host
  /// which builds a `MaterialApp` with this theme and *no* builder gets a
  /// transparent scaffold over nothing, which renders black — and it renders
  /// black silently, because nothing throws.
  ///
  /// So the pairing is not left to memory: [build] and [surface] go together,
  /// and a host with its own builder passes it as [inner] rather than choosing
  /// between the two.
  static TransitionBuilder surface([TransitionBuilder? inner]) {
    return (context, child) =>
        PaperBackground(child: inner == null ? child! : inner(context, child));
  }

  /// The bundled face each locale needs, for locales the engine's own font
  /// cannot draw at all. Latin and Cyrillic are absent because they render
  /// correctly as shipped.

  /// Every face the build knows of, with the reader's own in front.
  ///
  /// Order is the whole point. Chinese and Japanese share thousands of Han
  /// characters and draw a good many of them differently, so a single fixed
  /// list would hand one of the two readerships the other's letterforms.
  ///
  /// The rest are named even though only the reader's own is loaded at
  /// startup: a family that is not registered is skipped, and one that the
  /// language picker has since loaded is then found here without this list
  /// having to change. Latin in a level title still in its authored English
  /// is drawn by the engine's own font, which is always present.
  static List<String> scriptFallbacks(Locale locale) {
    final own = ScriptFonts.familyForLanguage(locale.languageCode);
    final rest = {...ScriptFonts.faceFor.values}..remove(own);
    return [?own, ...rest];
  }

  /// [base] with the reader's script at the front of the fallback list.
  ///
  /// Applied per build rather than baked into [build], because the answer
  /// depends on the locale and the locale can change under a running app.
  ///
  /// A reader whose face sets its own line height
  /// ([ScriptFonts.setsOwnLineHeight]) also gets every style with its height
  /// handed to the faces, so each line is as tall as the tallest face on it
  /// asks. That is every style, not every script: a line of Latin alone in
  /// that reader's game takes Roboto's own height, about 1.17 em, not
  /// Material's 1.33 to 1.5. Every other reader gets Material's heights,
  /// untouched.
  static ThemeData forLocale(ThemeData base, Locale locale) {
    final textTheme = base.textTheme.apply(
      fontFamilyFallback: scriptFallbacks(locale),
    );
    final face = ScriptFonts.familyForLanguage(locale.languageCode);
    return base.copyWith(
      textTheme: ScriptFonts.setsOwnLineHeight(face)
          ? textTheme.merge(_faceLineHeights)
          : textTheme,
    );
  }

  /// [style] with its lines [height] times its size apart, unless the theme
  /// has left the line height to the face -- which then keeps it.
  ///
  /// For the few places that set their own spacing rather than Material's.
  /// Writing `copyWith(height: 1.35)` there overrode the theme, so nastaliq was
  /// squeezed back to 1.35 in exactly the paragraphs long enough to wrap.
  static TextStyle? lineHeight(TextStyle? style, double height) {
    if (style == null || linesFromFace(style)) {
      return style;
    }
    return style.copyWith(height: height);
  }

  /// Whether the theme has left [style]'s line height to its face, so a box
  /// sized for Material's line heights may be too short for it.
  static bool linesFromFace(TextStyle? style) =>
      style?.height == kTextHeightNone;

  /// A strut that holds [style] to [height] em a line, for text standing on
  /// one line, or null where the theme has not left [style]'s line height to
  /// the face -- so every other script is set exactly as before.
  ///
  /// The face's own 2.5 em is what keeps a second line of nastaliq clear of
  /// the first, and a label of one line has no second line. What it still
  /// needs is room for its strokes, which stand past its line box at any
  /// height short of the face's, inside whatever holds it. So each caller
  /// passes the least height at which its strokes were measured to keep clear
  /// of the panel, the clip and the text around them at 100%, 115% and 130%
  /// text (docs/VISUAL_DESIGN.md, Typography) -- for a key's name and the note
  /// under P1 that is Material's own. The strut is forced, so a line with "P1"
  /// or a number on it is no taller than one without, and its leading comes
  /// evenly off the top and the bottom, so the strokes stay where the face's
  /// own line centres them.
  static StrutStyle? oneLine(TextStyle? style, double height) {
    if (style == null || !linesFromFace(style)) {
      return null;
    }
    final faces = style.fontFamilyFallback;
    return StrutStyle(
      fontFamily: faces == null || faces.isEmpty
          ? style.fontFamily
          : faces.first,
      fontSize: style.fontSize,
      height: height,
      leadingDistribution: TextLeadingDistribution.even,
      forceStrutHeight: true,
    );
  }

  static const _faceLineHeight = TextStyle(height: kTextHeightNone);

  /// Every slot of the text theme, so no style is left at Material's height.
  static const _faceLineHeights = TextTheme(
    displayLarge: _faceLineHeight,
    displayMedium: _faceLineHeight,
    displaySmall: _faceLineHeight,
    headlineLarge: _faceLineHeight,
    headlineMedium: _faceLineHeight,
    headlineSmall: _faceLineHeight,
    titleLarge: _faceLineHeight,
    titleMedium: _faceLineHeight,
    titleSmall: _faceLineHeight,
    bodyLarge: _faceLineHeight,
    bodyMedium: _faceLineHeight,
    bodySmall: _faceLineHeight,
    labelLarge: _faceLineHeight,
    labelMedium: _faceLineHeight,
    labelSmall: _faceLineHeight,
  );

  static ThemeData _build(CourierColors colors) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: colors.accent,
          brightness: colors.brightness,
        ).copyWith(
          primary: colors.accent,
          onPrimary: colors.onAccent,
          primaryContainer: colors.accentSurface,
          onPrimaryContainer: colors.accent,
          secondaryContainer: colors.accentSurface,
          onSecondaryContainer: colors.textPrimary,
          surface: colors.surface,
          onSurface: colors.textPrimary,
          onSurfaceVariant: colors.textSecondary,
          error: colors.danger,
          errorContainer: colors.dangerSurface,
          onErrorContainer: colors.danger,
          outline: colors.outline,
          outlineVariant: colors.slotEmpty,
        );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: colors.brightness,
    );

    return base.copyWith(
      // Transparent, not `colors.background`: the paper sheets are painted
      // once at the app root and every screen sits on them. An opaque scaffold
      // covers them completely, and the same flat colour underneath makes that
      // invisible until someone looks at the reference again.
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: Colors.transparent,
      dividerColor: colors.slotEmpty,
      extensions: <ThemeExtension<dynamic>>[colors],
      // Pressing something warms it, it does not drain it.
      //
      // Flutter's light defaults are a 40% grey -- #BCBCBC for the highlight
      // and #C8C8C8 for the splash -- and 40% of grey over an orange key is a
      // washed tan: the colour leaves and the key looks switched off at the
      // moment it is being used. Warm dark ink at a tenth instead, so a pressed
      // face reads as the same face turned away from the light. Measured on the
      // command key against its label: the grey left 6.53:1 and this leaves
      // 5.46:1, both well clear, so the change buys colour rather than spending
      // legibility.
      highlightColor: colors.outline.withValues(alpha: 0.10),
      splashColor: colors.outline.withValues(alpha: 0.09),
      // Material's default puts an 8px bar 2px in from the edge of the
      // scrollable, and the scrollable here is the 640-wide column the whole
      // game lives in. That left the bar two pixels from the header plaque --
      // near enough to read as touching it. So: wider, and hard against the
      // column edge rather than 2px inside it, with the room to move made on
      // the content side instead (the list's right padding).
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll(10),
        radius: const Radius.circular(5),
        crossAxisMargin: 0,
        // Off the top and bottom, so a full-length thumb does not run into the
        // rounded corners of the plaques it passes.
        mainAxisMargin: 8,
        thumbColor: WidgetStateProperty.resolveWith((states) {
          final hot =
              states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.dragged);
          return colors.outline.withValues(alpha: hot ? 0.42 : 0.26);
        }),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
          side: BorderSide(color: colors.outline, width: 2),
        ),
      ),
      textTheme: base.textTheme.apply(
        bodyColor: colors.textPrimary,
        displayColor: colors.textPrimary,
      ),
      // A disabled control keeps the sticker shape but loses its ink line and
      // its fill, so "cannot press this yet" reads from across the room without
      // falling back to Material's grey, which belongs to no palette here.
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              minimumSize: const Size(0, 48),
              disabledBackgroundColor: colors.stage,
              disabledForegroundColor: colors.textSecondary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ).copyWith(
              side: _stateSide(colors),
              shadowColor: WidgetStatePropertyAll(colors.shadowHard),
              elevation: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.pressed) ||
                    states.contains(WidgetState.disabled)) {
                  return 0;
                }
                return 2;
              }),
              overlayColor: _stateOverlay(colors),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style:
            OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48),
              foregroundColor: colors.textPrimary,
              disabledForegroundColor: colors.textSecondary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ).copyWith(
              side: _stateSide(colors),
              overlayColor: _stateOverlay(colors),
            ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.textSecondary,
          disabledForegroundColor: colors.slotEmpty,
          minimumSize: const Size(0, 44),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: colors.textPrimary,
          minimumSize: const Size(48, 48),
        ).copyWith(overlayColor: _stateOverlay(colors)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.textPrimary,
        contentTextStyle: TextStyle(color: colors.surface),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colors.textSecondary,
        textColor: colors.textPrimary,
      ),
    );
  }

  /// The ink outline every pressable control wears, dropped to a hairline once
  /// the control is disabled.
  static WidgetStateProperty<BorderSide> _stateSide(CourierColors colors) {
    return WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) {
        return BorderSide(color: colors.slotEmpty, width: 1.5);
      }
      return BorderSide(color: colors.outline, width: 2.5);
    });
  }

  static WidgetStateProperty<Color?> _stateOverlay(CourierColors colors) {
    return WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.pressed)) {
        return colors.accent.withValues(alpha: 0.12);
      }
      if (states.contains(WidgetState.hovered)) {
        return colors.accent.withValues(alpha: 0.07);
      }
      return null;
    });
  }
}
