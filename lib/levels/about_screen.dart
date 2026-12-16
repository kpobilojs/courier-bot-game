import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../analytics/consent.dart';
import '../l10n/labels.dart';
import '../main.dart' show appVersion;
import '../review/open_link.dart';
import '../review/review_listing.dart';
import '../theme/courier_colors.dart';
import '../theme/courier_layout.dart';
import '../theme/focus_ring.dart';
import '../theme/material_surface.dart';

/// The i beside the globe, which opens [AboutScreen].
///
/// Built like the globe and standing next to it, on the title line: the two
/// are the level list's only controls that are not a level, and a player
/// looking for either looks in the same place.
class AboutButton extends StatelessWidget {
  const AboutButton({this.consent, this.open, super.key});

  /// Handed to [AboutScreen.consent].
  final AnalyticsConsent? consent;

  /// Handed to [AboutScreen.open].
  final Future<bool> Function(Uri uri)? open;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    void show() => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AboutScreen(open: open, consent: consent),
      ),
    );

    return Semantics(
      container: true,
      button: true,
      label: courierText(context).about,
      // Its own node, and its own tap: the ink response's action is excluded
      // with the rest of its semantics, and a button a screen reader cannot
      // press is a label.
      onTap: show,
      excludeSemantics: true,
      child: CourierFocusRing(
        shape: CourierFocusShape.circle,
        // The globe's ring, so the two icons are one pair to the keyboard too.
        circleRadius: 19,
        child: InkResponse(
          onTap: show,
          radius: 24,
          focusColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(
              Icons.info_outline,
              size: 24,
              color: colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Who makes the game, which version this is, and the ways out to the privacy
/// page, the developer and the licences.
///
/// Nothing on it reports anything. The contact row, in a build that was given
/// one, opens a page in the player's browser, and whatever they write goes
/// from there. What the game does send is said in one line under Privacy, in
/// the player's language, and listed in full on the privacy page that row
/// opens (D-071).
///
/// In a build that asks before it reports, that line moves into a row of its
/// own under Privacy, which turns the counts on and off and says which they
/// are (D-071): "The game sends a few anonymous counts" is only true there
/// while the answer is Allow.
class AboutScreen extends StatelessWidget {
  const AboutScreen({
    this.open,
    this.consent,
    this.contactUrl = configuredContactUrl,
    super.key,
  });

  /// Takes the player to a link outside the game, and answers whether the
  /// platform took it.
  ///
  /// Null takes the platform's own way out (`lib/review/open_link.dart`). Where
  /// there is none -- anywhere but the web today -- the privacy and address
  /// rows stand still, with their second lines as text to read and copy,
  /// rather than as buttons that do nothing.
  final Future<bool> Function(Uri uri)? open;

  /// The player's answer about the anonymous counts, in a build that asks
  /// before it reports; null in one that does not, which has no row for it.
  final AnalyticsConsent? consent;

  /// Where "Questions, problems or ideas" leads, as an https address: in the
  /// public repository, its issue tracker.
  ///
  /// Given at build time rather than written here, because the address belongs
  /// to wherever the game is published from, not to the code. Empty -- every
  /// build that is not told -- leaves the row out rather than showing an
  /// address that goes nowhere, and so does anything [reviewListingFrom]
  /// refuses. The GitHub Pages deploy passes its own repository's issues page:
  ///
  ///     --dart-define=COURIER_CONTACT_URL=https://github.com/<owner>/<repo>/issues
  static const configuredContactUrl = String.fromEnvironment(
    'COURIER_CONTACT_URL',
  );

  /// The contact address this screen offers; [configuredContactUrl] unless a
  /// test says otherwise.
  final String contactUrl;

  /// The publisher the privacy page names. A name, so never translated.
  ///
  /// Latin inside a right-to-left line in Arabic and Urdu.
  /// `tool/l10n/build_arb.py` isolates the placeholder it fills in every
  /// language, so both places that show it read correctly.
  static const publisher = 'The Courier Bot Authors';

  /// The copy of `web/legal/privacy.html` that ships inside the build.
  ///
  /// Relative on purpose. The browser resolves it against the page the game
  /// was loaded from, so the site opens its own copy and the extension opens
  /// the one packed inside it -- which works offline, and is not a remote page
  /// the extension would have to reach.
  static final privacyPage = Uri(path: 'legal/privacy.html');

  /// The page [contactUrl] names, or null when there is none to offer.
  Uri? get contact => reviewListingFrom(contactUrl);

  /// How the contact row shows its address: without the scheme, which says
  /// nothing a reader needs.
  static String shownAddress(Uri uri) =>
      '${uri.host}${uri.path}'.replaceFirst(RegExp(r'/$'), '');

  @override
  Widget build(BuildContext context) {
    final text = courierText(context);
    final colors = CourierColors.of(context);
    final theme = Theme.of(context);
    final opener = open ?? (linksOpenOutside ? openOutside : null);
    final contact = this.contact;

    final screen = Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The level list's geometry, so the plaque and the rows land where
            // the header and the cards were: a full-width scroll view padded to
            // the column (#43), and the right gutter that leaves the scrollbar
            // room on a narrow window.
            final side = ((constraints.maxWidth - courierColumnWidth) / 2)
                .clamp(0.0, double.infinity);
            final rightGutter = side > 0 ? 16.0 : 26.0;

            return ListView(
              padding: EdgeInsets.symmetric(horizontal: side),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 22, 18),
                  child: CourierMaterialSurface(
                    radius: 14,
                    rimWidth: 5,
                    quiet: true,
                    fasteners: true,
                    shadowDepth: 4,
                    // 8 on the arrow's side, which brings its own 10, and 18
                    // on the other, as on the level list's header. By start
                    // and end, so in Arabic and Urdu the arrow on the right
                    // sits as close to its edge as it does on the left.
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      8,
                      14,
                      18,
                      14,
                    ),
                    child: Row(
                      children: [
                        _BackButton(label: text.backToList),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Semantics(
                            // What a screen reader calls this screen. The
                            // plaque shows the game's name instead, which is
                            // the thing a sighted player is looking for.
                            container: true,
                            label: text.about,
                            header: true,
                            namesRoute: true,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  text.appTitle,
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -0.4,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  text.aboutVersion(appVersion),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colors.textSecondary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 4, rightGutter, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Shown where the page cannot be opened too, standing
                      // still: the line under the label is the game saying
                      // that it reports, and that is owed on every platform,
                      // not only on those with a link (D-071).
                      _AboutRow(
                        icon: Icons.privacy_tip_outlined,
                        label: text.aboutPrivacy,
                        detail: consent == null
                            ? text.aboutPrivacyCounts
                            : null,
                        hint: text.aboutOpensNewTab,
                        trailing: Icons.open_in_new,
                        seed: 1,
                        onTap: opener == null
                            ? null
                            : () => opener(privacyPage),
                      ),
                      if (consent case final consent?) ...[
                        const SizedBox(height: 10),
                        _CountsRow(consent: consent),
                      ],
                      if (contact != null) ...[
                        const SizedBox(height: 10),
                        _AboutRow(
                          icon: Icons.forum_outlined,
                          label: text.aboutContact,
                          detail: shownAddress(contact),
                          hint: text.aboutOpensNewTab,
                          trailing: Icons.open_in_new,
                          seed: 2,
                          onTap: opener == null ? null : () => opener(contact),
                        ),
                      ],
                      const SizedBox(height: 10),
                      _AboutRow(
                        icon: Icons.article_outlined,
                        label: text.aboutLicences,
                        trailing: Icons.chevron_right,
                        seed: 3,
                        onTap: () => showLicensePage(
                          context: context,
                          applicationName: text.appTitle,
                          applicationVersion: appVersion,
                          applicationLegalese: text.aboutPublisher(publisher),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  child: Text(
                    text.aboutPublisher(publisher),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );

    return _EscapeGoesBack(child: screen);
  }
}

/// Esc does what the back arrow does, as it does on a level (D-069).
///
/// Its own intent rather than the platform's [DismissIntent], which Esc already
/// means: the scaffold answers that one first, to close a drawer, and with no
/// drawer the answer is "not now", which ends the search there. The focus lets
/// the key reach the screen before anything on it has been tabbed to, and is
/// no Tab stop of its own.
class _EscapeGoesBack extends StatelessWidget {
  const _EscapeGoesBack({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.escape, includeRepeats: false):
            _BackIntent(),
      },
      child: Actions(
        actions: {
          _BackIntent: CallbackAction<_BackIntent>(
            onInvoke: (_) => Navigator.of(context).maybePop(),
          ),
        },
        child: Focus(
          autofocus: true,
          skipTraversal: true,
          includeSemantics: false,
          child: child,
        ),
      ),
    );
  }
}

class _BackIntent extends Intent {
  const _BackIntent();
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    void back() => Navigator.of(context).maybePop();

    return Semantics(
      container: true,
      button: true,
      label: label,
      onTap: back,
      excludeSemantics: true,
      child: CourierFocusRing(
        shape: CourierFocusShape.circle,
        circleRadius: 21,
        child: InkResponse(
          onTap: back,
          radius: 24,
          focusColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(
              Icons.arrow_back,
              size: 24,
              color: CourierColors.of(context).textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Anonymous counts: On or Off, and pressing it says the other (D-071).
///
/// Built like the rows around it and pressed like them, by pointer or by Tab
/// and Enter, with the same ring. To a screen reader it is a switch, on or
/// off, named with the line under it. Off is also how a player who has not
/// answered the card finds it: nothing is sent then either.
///
/// Pressing Off is an Allow, and a player can come here before reading the
/// card, so the line under Off says what turning it on sends as well as that
/// nothing is sent now: the agreement is never given before the disclosure.
class _CountsRow extends StatelessWidget {
  const _CountsRow({required this.consent});

  final AnalyticsConsent consent;

  @override
  Widget build(BuildContext context) {
    final text = courierText(context);
    return ValueListenableBuilder<ConsentChoice>(
      valueListenable: consent,
      builder: (context, choice, _) {
        final on = choice == ConsentChoice.allowed;
        return _AboutRow(
          icon: Icons.insights_outlined,
          label: on ? text.aboutCountsOn : text.aboutCountsOff,
          detail: on ? text.aboutPrivacyCounts : text.aboutCountsOffDetail,
          trailing: on ? Icons.toggle_on : Icons.toggle_off,
          toggled: on,
          seed: 4,
          onTap: on ? consent.decline : consent.allow,
        );
      },
    );
  }
}

/// One way out of the screen, built like a level card: a maple face in an iron
/// rim that presses into its shadow. Or, with [toggled], a switch built the
/// same way.
class _AboutRow extends StatelessWidget {
  const _AboutRow({
    required this.icon,
    required this.label,
    required this.trailing,
    required this.seed,
    this.detail,
    this.hint,
    this.toggled,
    this.onTap,
  });

  final IconData icon;
  final String label;

  /// A second line under the label, and part of what a screen reader says for
  /// the row: the address the contact row opens, so nobody has to open it to
  /// find out, or what the game sends, so nobody has to open the
  /// privacy page to learn that it sends anything.
  final String? detail;

  /// What pressing it does that the player cannot see from here.
  final String? hint;

  /// Where it leads: out of the game, or to another screen inside it. For a
  /// switch, which way it is set.
  final IconData trailing;
  final int seed;

  /// Null for a row that leads somewhere. For a row that switches something,
  /// whether it is on: a screen reader then hears a switch rather than a
  /// button, and the trailing mark is the accent only while it is on.
  final bool? toggled;

  /// Null where the platform cannot follow the link. The row then stands
  /// still and its [detail] can be selected and copied.
  final VoidCallback? onTap;

  /// A switch's mark, turned round in a right-to-left language.
  ///
  /// On puts the knob at the end of the track, which is the left in Arabic
  /// and Urdu, as Flutter's own `Switch` draws it. The toggle glyphs are drawn
  /// for left to right and do not mirror themselves, so unturned an Urdu On
  /// would show the knob where Off has it. The other marks already follow the
  /// direction or have none to follow.
  Widget _mirroredIfSwitch(BuildContext context, Widget mark) {
    if (toggled == null || Directionality.of(context) != TextDirection.rtl) {
      return mark;
    }
    return Transform.flip(flipX: true, child: mark);
  }

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    final theme = Theme.of(context);
    final detailStyle = theme.textTheme.labelMedium?.copyWith(
      color: colors.textSecondary,
    );
    final detail = this.detail;
    final tap = onTap;

    final content = Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(icon, size: 24, color: colors.textSecondary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                if (detail != null) ...[
                  const SizedBox(height: 3),
                  if (tap == null)
                    SelectableText(detail, style: detailStyle)
                  else
                    Text(detail, style: detailStyle),
                ],
              ],
            ),
          ),
          if (tap != null) ...[
            const SizedBox(width: 8),
            // The accent, as on a level card's chevron. A switch that is off
            // is the secondary ink instead, so its state is told by the word
            // in the label, the mark's shape and its colour, not colour alone.
            _mirroredIfSwitch(
              context,
              Icon(
                trailing,
                size: toggled == null ? 24 : 34,
                color: toggled == false ? colors.textSecondary : colors.accent,
              ),
            ),
          ],
        ],
      ),
    );

    if (tap == null) {
      return CourierMaterialSurface(
        radius: 11,
        rimWidth: 5,
        quiet: true,
        seed: seed,
        child: content,
      );
    }

    return Semantics(
      container: true,
      button: toggled == null,
      toggled: toggled,
      label: detail == null ? label : '$label\n$detail',
      hint: hint,
      onTap: tap,
      excludeSemantics: true,
      child: CourierPressSurface(
        radius: 11,
        rimWidth: 5,
        quiet: true,
        seed: seed,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
            onTap: tap,
            focusColor: Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            child: content,
          ),
        ),
      ),
    );
  }
}
