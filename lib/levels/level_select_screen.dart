import 'package:flutter/material.dart';

import '../game/domain/level_definition.dart';
import '../theme/courier_layout.dart';
import '../analytics/analytics.dart';
import '../analytics/consent.dart';
import '../analytics/consent_card.dart';
import '../l10n/labels.dart';
import '../l10n/languages.dart';
import '../game/presentation/board_thumbnail.dart';
import '../game/presentation/game_screen.dart';
import '../progression/progression_controller.dart';
import '../review/review_invitation.dart';
import '../theme/courier_colors.dart';
import '../theme/material_surface.dart';
import 'about_screen.dart';
import 'language_picker.dart';

class LevelSelectScreen extends StatelessWidget {
  const LevelSelectScreen({
    required this.progression,
    required this.language,
    this.analytics = const NoAnalytics(),
    this.consent,
    this.reviewInvitation,
    this.open,
    super.key,
  });

  final ProgressionController progression;
  final LocaleController language;
  final Analytics analytics;

  /// The player's answer about the anonymous counts, in a build that asks
  /// before it reports (D-071). Unanswered, the question stands at the top of
  /// the list; answered or null, nothing does. The About screen's row changes
  /// it either way.
  final AnalyticsConsent? consent;

  /// Takes the player to a page outside the game: the privacy page, from the
  /// consent card and the About screen. Null takes the platform's own way out
  /// (`lib/review/open_link.dart`).
  final Future<bool> Function(Uri uri)? open;

  /// Handed to every level, which asks it with its catalogue position. Null in
  /// a build with no store listing to invite to (D-052).
  final ReviewInvitation? reviewInvitation;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);

    return Scaffold(
      body: SafeArea(
        child: AnimatedBuilder(
          animation: progression,
          builder: (context, _) {
            final completedCount = progression.catalog.levels
                .where((level) => progression.isCompleted(level.id))
                .length;

            return LayoutBuilder(
              builder: (context, constraints) {
                // The scroll view fills the window; the column is made by
                // padding the slivers (#43). Inside the column, as it was
                // before, the wheel only worked over the cards -- two thirds
                // of a desktop tab ignored it.
                final side = ((constraints.maxWidth - courierColumnWidth) / 2)
                    .clamp(0.0, double.infinity);
                // 26 on the right, not 16: the scrollbar runs down the edge of
                // the *scroll view*, and on a narrow window that edge is also
                // the edge of the cards, which used to end six points short of
                // it. Once there is a margin the bar sits out in it and the
                // compensation would only push the cards off centre.
                final rightGutter = side > 0 ? 16.0 : 26.0;

                return CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: side),
                      sliver: SliverToBoxAdapter(
                        child: _Header(
                          completedCount: completedCount,
                          total: progression.catalog.length,
                          language: language,
                          consent: consent,
                          open: open,
                        ),
                      ),
                    ),
                    // Under the header and above the first level: the first
                    // thing on the first screen, and never over a level
                    // (D-066). The cards' own margins, so it lines up with
                    // them.
                    if (consent case final consent?)
                      ValueListenableBuilder<ConsentChoice>(
                        valueListenable: consent,
                        builder: (context, choice, _) =>
                            choice == ConsentChoice.unasked
                            ? SliverPadding(
                                padding: EdgeInsets.fromLTRB(
                                  16 + side,
                                  0,
                                  rightGutter + side,
                                  14,
                                ),
                                sliver: SliverToBoxAdapter(
                                  child: ConsentCard(
                                    consent: consent,
                                    open: open,
                                  ),
                                ),
                              )
                            : const SliverToBoxAdapter(),
                      ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        16 + side,
                        4,
                        rightGutter + side,
                        24,
                      ),
                      sliver: SliverList.separated(
                        itemCount: progression.catalog.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final level = progression.catalog[index];
                          return _LevelCard(
                            level: level,
                            number: index + 1,
                            unlocked: progression.isUnlocked(index),
                            opensInDays: progression.daysUntilUnlock(index),
                            completed: progression.isCompleted(level.id),
                            onTap: () => _openLevel(context, index),
                          );
                        },
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: side),
                      sliver: SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                          child: Text(
                            courierText(context).offlineFooter,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: colors.textSecondary),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _openLevel(BuildContext context, int index) async {
    final navigator = Navigator.of(context);
    await navigator.push(_routeFor(index, navigator));
  }

  MaterialPageRoute<void> _routeFor(int index, NavigatorState navigator) {
    final level = progression.catalog[index];
    // The same gate the list draws a padlock for. Without this the Next button
    // walked straight past it: the list said a level opened tomorrow and
    // finishing the one before it opened it today.
    final hasNext = progression.isUnlocked(index + 1);

    return MaterialPageRoute<void>(
      builder: (_) => GameScreen(
        analytics: analytics,
        reviewInvitation: reviewInvitation,
        level: level,
        levelNumber: index + 1,
        levelCount: progression.catalog.length,
        // A level already delivered needs no lesson; one abandoned half-way
        // still does, so this is derived from progress rather than from a
        // "seen it once" flag.
        showDemo: !progression.isCompleted(level.id),
        onCompleted: (commandCount) {
          return progression.completeLevel(level.id, commandCount);
        },
        onNext: hasNext
            ? () {
                navigator.pushReplacement(_routeFor(index + 1, navigator));
              }
            : null,
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.completedCount,
    required this.total,
    required this.language,
    required this.consent,
    required this.open,
  });

  final int completedCount;
  final int total;
  final LocaleController language;
  final AnalyticsConsent? consent;
  final Future<bool> Function(Uri uri)? open;

  @override
  Widget build(BuildContext context) {
    final text = courierText(context);
    final colors = CourierColors.of(context);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 22, 18),
      child: CourierMaterialSurface(
        radius: 14,
        rimWidth: 5,
        quiet: true,
        fasteners: true,
        shadowDepth: 4,
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    text.appTitle,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                // On the title line, where a player scanning an unreadable
                // screen for a way out looks first, and clear of the level
                // cards so it is not mistaken for one of them. The About i
                // stands on its inner side, so the globe keeps the corner.
                AboutButton(consent: consent, open: open),
                LanguageButton(controller: language),
              ],
            ),
            // Under the title line rather than beside the keys: next to two of
            // them the tagline wrapped on a 390-point phone, and a translation
            // is usually longer than the English.
            Text(
              text.appTagline,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : completedCount / total,
                      minHeight: 8,
                      backgroundColor: colors.surfaceMuted,
                      valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  text.progressCount(completedCount, total),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.level,
    required this.number,
    required this.unlocked,
    required this.opensInDays,
    required this.completed,
    required this.onTap,
  });

  final LevelDefinition level;
  final int number;
  final bool unlocked;

  /// How many days until this level opens, or null once it has.
  final int? opensInDays;
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = courierText(context);
    final colors = CourierColors.of(context);
    final theme = Theme.of(context);

    final title = levelTitleOf(context, level);
    return Semantics(
      button: unlocked,
      enabled: unlocked,
      // Says what the card says, because the card's own semantics are
      // excluded and this is the whole of it. It used to announce a best
      // command count and nothing about the slots; both are the same number,
      // and the slot count is the one that means something before the level is
      // played.
      label: completed
          ? text.levelCardSolved(number, title)
          : unlocked
          ? text.levelCardNotSolved(number, title)
          : text.levelCardLocked(number, title, opensIn(text, opensInDays)),
      excludeSemantics: true,
      child: CourierPressSurface(
        enabled: unlocked,
        radius: 11,
        rimWidth: 5,
        quiet: true,
        seed: number,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
            onTap: unlocked ? onTap : null,
            // The surface draws the keyboard's ring instead (D-069). A locked
            // card is no Tab stop, as it is no button.
            focusColor: Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            child: Container(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  BoardThumbnail(level: level, size: 58, dimmed: !unlocked),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Text(
                              '$number',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colors.textSecondary,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                title,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: unlocked
                                      ? colors.textPrimary
                                      : colors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        _LevelMeta(
                          level: level,
                          unlocked: unlocked,
                          opensInDays: opensInDays,
                          completed: completed,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // The accent, the same blue as the P1 tag on the card's own
                  // meta line: two blue marks on one card that are not the same
                  // blue read as two different meanings.
                  //
                  // It was the accent's dark end for a while, because the
                  // chevron sits where the face is darkest and the pair
                  // measured 2.95:1 -- under the 3:1 a graphical control needs.
                  // The face is flatter now that the sweep falls off with the
                  // surface's size, and the number was re-measured on the built
                  // site rather than assumed: 3.66:1.
                  Icon(
                    unlocked ? Icons.chevron_right : Icons.lock_outline,
                    size: 28,
                    color: unlocked ? colors.accent : colors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LevelMeta extends StatelessWidget {
  const _LevelMeta({
    required this.level,
    required this.unlocked,
    required this.opensInDays,
    required this.completed,
  });

  final LevelDefinition level;
  final bool unlocked;

  /// How many days until this level opens, or null once it has.
  final int? opensInDays;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final text = courierText(context);
    final colors = CourierColors.of(context);

    if (!unlocked) {
      return Text(
        opensIn(text, opensInDays),
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: colors.textSecondary),
      );
    }

    return Wrap(
      // Wider than it was: the tags used to be told apart by their boxes, and
      // without them the gap is what does it.
      spacing: 16,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // "Solved", not "Best 7". A level's slots are exactly as long as its
        // shortest program (D-026), so a solve is always at par and "Best 7"
        // beside "7 slots" is the same number twice -- the owner read one of
        // them as a bug, which is fair, because a number that never varies is
        // not a score.
        //
        // The slot count stays because it says something before the level is
        // played: how long the program may be.
        if (completed)
          _Tag(icon: Icons.check, label: text.tagSolved, color: colors.success)
        else
          _Tag(
            icon: Icons.play_arrow,
            label: text.tagNotSolved,
            color: colors.textSecondary,
          ),
        // No par badge either, for the same reason: every solve is at par and a
        // star nobody can miss is decoration.
        _Tag(
          icon: Icons.view_module_outlined,
          label: text.tagSlots(level.instructionLimit),
          color: colors.textSecondary,
        ),
        if (level.procedureEnabled)
          _Tag(
            icon: Icons.repeat,
            label: text.tagProcedure(level.procedureSlots),
            color: colors.accent,
          ),
      ],
    );
  }
}

/// One fact about a level, under its name.
///
/// It used to be a rimmed face. On a card that is itself one large button that
/// made two small boxes inside it look like two more buttons, and neither of
/// them does anything. The icon opens the tag and the colour says what kind it
/// is; a frame was adding nothing either of those did not already do.
class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

/// When a locked level opens, in words.
///
/// Levels accrue one per calendar day (D-023), so a list of locked ones is a
/// countdown, not one repeated sentence. Null means it is open already, and
/// nothing below one day is reachable -- the level a day away is the first
/// locked one -- so both fall back to the phrase that was there before rather
/// than inventing a tense for a case that cannot happen.
String opensIn(AppLocalizations text, int? days) {
  if (days == null || days <= 1) {
    return text.opensTomorrow;
  }
  return text.opensInDays(days);
}
