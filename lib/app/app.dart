import 'package:flutter/material.dart';

import '../analytics/analytics.dart';
import '../analytics/consent.dart';
import '../l10n/app_localizations.dart';
import '../l10n/languages.dart';
import '../levels/level_select_screen.dart';
import '../progression/progression_controller.dart';
import '../review/review_invitation.dart';
import '../theme/courier_theme.dart';

class CourierBotApp extends StatelessWidget {
  const CourierBotApp({
    required this.progression,
    required this.language,
    this.analytics = const NoAnalytics(),
    this.consent,
    this.reviewInvitation,
    super.key,
  });

  final ProgressionController progression;
  final LocaleController language;
  final Analytics analytics;

  /// The player's answer about the anonymous counts, in a build that asks
  /// before it reports; null in one that does not, which shows no card and no
  /// About row (`Reporting.asksFirst`).
  final AnalyticsConsent? consent;
  final ReviewInvitation? reviewInvitation;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale?>(
      valueListenable: language,
      builder: (context, chosen, _) => _app(chosen),
    );
  }

  Widget _app(Locale? chosen) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Courier Bot',
      // The game follows the device. Two non-programmers stalled on the
      // opening level, one of them because every word on it was English, and
      // the owner's answer was the ten most-spoken languages before the next
      // deploy. An unlisted locale falls back to English, which is what every
      // player got before.
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Null until the player opens the globe, and then their answer for
      // good: the one thing the device cannot be argued out of is a browser
      // set to a language its owner does not read.
      locale: chosen,
      // One theme by decision (D-017); pinned so a phone in dark mode does not
      // fall back to Material's dark defaults anywhere.
      theme: CourierTheme.build(),
      themeMode: ThemeMode.light,
      // The phone-shaped column that D-025 asked for is applied per screen
      // rather than here -- see `lib/theme/courier_layout.dart`. Wrapping every
      // route in it put the level list's scroll view inside the column, which
      // left the wheel doing nothing over the rest of a wide window (#43).
      builder: CourierTheme.surface(
        (context, child) => Theme(
          // Inside the builder, so the reader's locale is already known: the
          // face that draws their script goes to the front of the fallback
          // list. Without this the four scripts the engine cannot draw come
          // out as empty boxes on the web build, which has no font CDN to
          // fall back to.
          data: CourierTheme.forLocale(
            Theme.of(context),
            Localizations.localeOf(context),
          ),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
      home: LevelSelectScreen(
        progression: progression,
        language: language,
        analytics: analytics,
        consent: consent,
        reviewInvitation: reviewInvitation,
      ),
    );
  }
}
