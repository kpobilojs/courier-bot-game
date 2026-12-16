import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'analytics/consent.dart';
import 'analytics/reporting.dart';
import 'app/app.dart';
import 'app/boot_overlay.dart';
import 'l10n/languages.dart';
import 'levels/level_catalog.dart';
import 'levels/level_loader.dart';
import 'persistence/access_clock.dart';
import 'persistence/local_progress_repository.dart';
import 'progression/progression_controller.dart';
import 'review/review_invitation.dart';
import 'theme/script_fonts.dart';

/// Kept in step with `pubspec.yaml` and the extension manifest (D-022), so a
/// change in the numbers can be attributed to a release.
/// `test/one_version_number_test.dart` fails when they differ, and
/// `tool/build_extension.sh` refuses to pack.
const appVersion = '0.1.3';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The bundled faces are OFL fonts and their licence goes where they go. This
  // only registers it; nothing is read unless the licences are asked for.
  ScriptFonts.registerLicense();

  final preferences = SharedPreferencesAsync();
  final language = await LocaleController.create(preferences);
  // Before the first frame, and only this one face. Fonts are no longer
  // declared in the pubspec, because a declared font is fetched at startup
  // whatever the reader's language -- 1.7 MB of scripts most players cannot
  // read (D-067).
  await ScriptFonts.ensureForLanguage(
    language.value?.languageCode ??
        LocaleController.deviceLanguage(
          WidgetsBinding.instance.platformDispatcher.locales,
        ),
  );
  final catalog = await const LevelLoader().loadStarterCatalog();
  // Which levels are open is the build surface's rule: the calendar on the
  // website, in the extension and on Android, the whole catalogue on itch.io
  // (D-078). A surface the game does not name keeps the calendar, which is
  // both the conservative answer and consistent with such a build reporting
  // nothing at all.
  final surface = Reporting.surfaceNamed(Reporting.surface);
  final access = await AccessClock(preferences).resolve(
    total: catalog.length,
    request: Uri.base.toString(),
    calendarApplies: surface == null || Reporting.calendarApplies(surface),
  );
  final progression = await ProgressionController.create(
    catalog: catalog,
    repository: LocalProgressRepository(preferences),
    unlockedCount: access.unlocked,
  );

  // Collection is off unless an endpoint is configured at build time, so a
  // build that collects nothing is the default rather than an oversight
  // (see lib/analytics/analytics.dart). It is off too for a session that
  // skipped the calendar with a testing switch, `?open=all` on the test site
  // among them, and every report says which surface sent it. The Chrome
  // extension sends nothing, `opened` included, until the player allows it on
  // the level list's card or on the About screen (D-071). `openSession`
  // decides all of it from `access` and the stored answer and only then sends
  // `opened`, so a session unlocked by a testing switch, or an extension
  // nobody has said yes to, sends nothing at all. A surface that opens the
  // whole catalogue by its own rule is not that case and does report (D-078):
  // those are players, not somebody reviewing the game.
  // test/analytics/reporting_test.dart holds this call to that shape.
  final reporting = await Reporting.openSession(
    access: access,
    consent: ConsentStore(preferences),
    edition: LevelCatalog.edition,
    version: appVersion,
  );

  // Null unless the build was given the store listing's URL, which no build is
  // yet: the store assigns the address at first upload (D-052).
  final reviewInvitation = await ReviewInvitation.load(preferences);

  runApp(
    CourierBotApp(
      progression: progression,
      language: language,
      analytics: reporting.analytics,
      consent: reporting.consent,
      reviewInvitation: reviewInvitation,
    ),
  );

  // Not before this. Everything above -- preferences, forty-two level files,
  // the progression -- happens after the engine has put its view in the DOM,
  // which is what the page used to treat as "loaded".
  WidgetsBinding.instance.addPostFrameCallback((_) => hideBootOverlay());
}
