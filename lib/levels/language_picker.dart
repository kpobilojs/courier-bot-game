import 'package:flutter/material.dart';

import '../theme/courier_layout.dart';

import '../l10n/labels.dart';
import '../l10n/languages.dart';
import '../theme/courier_colors.dart';
import '../theme/focus_ring.dart';
import '../theme/script_fonts.dart';
import '../theme/tactile_press.dart';

/// The globe that opens the language list.
///
/// It sits on the level list rather than behind a settings screen because the
/// player who needs it cannot read the way to a settings screen. A globe and
/// thirteen names, each in its own script, is the whole control: nothing on
/// it has to be understood in a language the reader does not have.
class LanguageButton extends StatelessWidget {
  const LanguageButton({required this.controller, super.key});

  final LocaleController controller;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);

    final globe = InkResponse(
      onTap: () => _open(context),
      radius: 24,
      focusColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(Icons.language, size: 24, color: colors.textSecondary),
      ),
    );
    return Semantics(
      button: true,
      label: courierText(context).language,
      excludeSemantics: true,
      // Clear of the glyph, and of the About i beside it (D-069).
      child: CourierFocusRing(
        shape: CourierFocusShape.circle,
        circleRadius: 19,
        child: globe,
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    final chosen = await showModalBottomSheet<GameLanguage>(
      context: context,
      showDragHandle: true,
      // Thirteen rows do not fit a phone in one screen, and a sheet that
      // cannot grow would hide the last languages behind a scroll the player
      // has no reason to expect.
      isScrollControlled: true,
      builder: (sheetContext) => _LanguageSheet(
        selected: Localizations.localeOf(context).languageCode,
        // The one screen that shows all thirteen scripts at once, and so the
        // one that needs every face. Asked for here rather than at startup:
        // this is the only place the cost buys the reader anything.
        fonts: ScriptFonts.ensureAll(),
      ),
    );
    if (chosen != null) {
      await controller.choose(chosen);
    }
  }
}

class _LanguageSheet extends StatelessWidget {
  const _LanguageSheet({required this.selected, required this.fonts});

  /// The language the game is drawn in right now, whether the player picked
  /// it or the device did.
  final String selected;

  /// The faces the rows are written in, still arriving.
  final Future<void> fonts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = CourierColors.of(context);

    return SafeArea(
      // The width used to come from the wrapper around every route; that moved
      // per screen for #43, so the sheet now says it itself. Without this it
      // spreads across a desktop tab while the list behind it stays a column.
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: courierColumnWidth,
          maxHeight: MediaQuery.sizeOf(context).height * 0.75,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(
                courierText(context).language,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Flexible(
              child: FutureBuilder<void>(
                future: fonts,
                builder: (context, snapshot) {
                  // A name in a script the build has not loaded yet is a row
                  // of empty boxes, which is exactly what this list must never
                  // be. Better a moment of nothing than a moment of nonsense.
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  return ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: gameLanguages.length,
                    itemBuilder: (context, index) {
                      final language = gameLanguages[index];
                      final current = language.code == selected;
                      final row = TactilePress(
                        borderRadius: BorderRadius.zero,
                        depth: 0.02,
                        child: ListTile(
                          focusColor: Colors.transparent,
                          // Its own name, so it is not read in a language the
                          // reader is trying to leave. Laid out in the screen's
                          // direction rather than the language's: an Arabic name
                          // is one right-to-left run and shapes correctly either
                          // way, and giving it its own direction only threw two
                          // rows of thirteen to the far edge, which reads as a
                          // fault rather than as respect.
                          title: Text(
                            language.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: current
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              // Its own face, named rather than left to the
                              // fallback order. That order puts the reader's
                              // script first and the rest behind it, so in an
                              // English list "日本語" came out in the Chinese
                              // face and "اردو" in Arabic naskh: the right
                              // characters in another language's hand. A row
                              // that names a language in itself has to be set
                              // in it too.
                              fontFamily: ScriptFonts.familyForLanguage(
                                language.code,
                              ),
                            ),
                          ),
                          trailing: current
                              ? Icon(Icons.check, color: colors.accent)
                              : null,
                          onTap: () =>
                              Navigator.of(context).pop<GameLanguage>(language),
                        ),
                      );
                      // Inside the row, which runs to the sheet's edges, and
                      // the list clips there.
                      return CourierFocusRing(outset: -4, child: row);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
