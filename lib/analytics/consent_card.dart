import 'package:flutter/material.dart';

import '../l10n/labels.dart';
import '../levels/about_screen.dart';
import '../review/open_link.dart';
import '../theme/compact_key.dart';
import '../theme/courier_colors.dart';
import '../theme/focus_ring.dart';
import '../theme/material_surface.dart';
import '../theme/script_fonts.dart';
import 'consent.dart';

/// The question the Chrome extension asks before it sends anything (D-071):
/// what the anonymous counts are, why the game wants them, the way to the
/// privacy page, and two answers.
///
/// At the top of the level list, which is the first screen the game shows, so
/// the player meets it before anything could be sent and before the guided
/// first level, which it never covers (D-066). It is not a dialog, and it
/// stands in front of nothing: every level can be opened with it showing, and
/// nothing is sent while it waits. It goes when it is answered, and the answer
/// is kept, so it is shown until then and never after.
///
/// **Allow and No thanks are the same key.** The same maple, the same size,
/// side by side, neither blue: a consent that pushes one answer is not the
/// player's choice, and AGENTS.md rules out experimenting with privacy
/// choices. The answer can be changed later on the About screen.
class ConsentCard extends StatefulWidget {
  const ConsentCard({required this.consent, this.open, super.key});

  final AnalyticsConsent consent;

  /// Takes the player to the privacy page, as on the About screen. Null takes
  /// the platform's own way out; where there is none the link is left out,
  /// rather than shown doing nothing, and the sentence above it still says
  /// what is sent.
  final Future<bool> Function(Uri uri)? open;

  @override
  State<ConsentCard> createState() => _ConsentCardState();
}

class _ConsentCardState extends State<ConsentCard> {
  /// Listens for the keyboard anywhere inside the card.
  final _within = FocusNode(
    canRequestFocus: false,
    skipTraversal: true,
    debugLabel: 'consent card',
  );

  /// The card's last stop, which the keyboard leaves the card from.
  final _allow = FocusNode(debugLabel: 'consent allow');

  @override
  void dispose() {
    _within.dispose();
    _allow.dispose();
    super.dispose();
  }

  /// Answers, and keeps the keyboard where it was going.
  ///
  /// The answer takes the card away, and the key the keyboard pressed with it.
  /// Flutter would then hand the focus back to the screen, and the next Tab
  /// would start again at About. So a keyboard inside the card is passed on to
  /// whatever follows the card, the first level, as D-069 hands on focus from
  /// a key that goes away. From Allow, the card's last stop, that is one step;
  /// from anywhere else in the card the keyboard is put on Allow first.
  Future<void> _answer(Future<void> Function() answer) async {
    if (_within.hasFocus) {
      if (!_allow.hasPrimaryFocus) {
        _allow.requestFocus();
        // A focus request lands in a microtask, and moving on from Allow
        // needs Allow to have it.
        await Future<void>.microtask(() {});
      }
      if (mounted && _allow.hasPrimaryFocus) {
        _allow.nextFocus();
      }
    }
    await answer();
  }

  @override
  Widget build(BuildContext context) {
    final text = courierText(context);
    final colors = CourierColors.of(context);
    final theme = Theme.of(context);
    final opener = widget.open ?? (linksOpenOutside ? openOutside : null);
    // Nastaliq needs the line height its face asks for, as in the review
    // invitation (lib/review/review_invitation_prompt.dart); every other
    // script is set at 1.35.
    final ownLineHeight =
        ScriptFonts.familyForLanguage(
          Localizations.localeOf(context).languageCode,
        ) ==
        'Noto Nastaliq Urdu';

    final keys = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        CourierCompactKey(
          label: text.consentDecline,
          onTap: () => _answer(widget.consent.decline),
        ),
        CourierCompactKey(
          label: text.consentAllow,
          focusNode: _allow,
          onTap: () => _answer(widget.consent.allow),
        ),
      ],
    );

    return Focus(
      focusNode: _within,
      includeSemantics: false,
      child: FocusTraversalGroup(
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          child: CourierQuietPanel(
            radius: 11,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 10),
                      child: Icon(
                        Icons.insights_outlined,
                        size: 22,
                        color: colors.textSecondary,
                      ),
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          text.consentTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                            height: ownLineHeight ? kTextHeightNone : null,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  text.consentBody,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.textPrimary,
                    height: ownLineHeight ? kTextHeightNone : 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                // A wrap, not a row: the link on the start side and the two
                // answers on the end side while they fit, and the answers on
                // a line of their own when a phone or a long translation does
                // not leave room for both.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    if (opener != null)
                      _PrivacyLink(
                        label: text.aboutPrivacy,
                        hint: text.aboutOpensNewTab,
                        onTap: () => opener(AboutScreen.privacyPage),
                      ),
                    keys,
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Privacy", as a link: the accent, the arrow out of the box, and no face,
/// because it is a way to read more rather than an answer.
class _PrivacyLink extends StatelessWidget {
  const _PrivacyLink({
    required this.label,
    required this.hint,
    required this.onTap,
  });

  final String label;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    return Semantics(
      container: true,
      link: true,
      label: label,
      hint: hint,
      onTap: onTap,
      excludeSemantics: true,
      child: CourierFocusRing(
        radius: 6,
        child: InkWell(
          onTap: onTap,
          focusColor: Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          child: ConstrainedBox(
            // The same touch floor as the keys beside it.
            constraints: const BoxConstraints(
              minHeight: CourierCompactKey.height,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: colors.accent,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                      decorationColor: colors.accent,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.open_in_new, size: 16, color: colors.accent),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
