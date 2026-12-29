import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'analytics/consent.dart';
import 'analytics/reporting.dart';
import 'app/app.dart';
import 'app/boot_overlay.dart';
import 'l10n/languages.dart';
import 'levels/level_loader.dart';
import 'persistence/local_progress_repository.dart';
import 'persistence/retired_keys.dart';
import 'progression/progression_controller.dart';
import 'review/review_invitation.dart';
import 'theme/script_fonts.dart';

/// Kept in step with `pubspec.yaml` and the extension manifest (D-022), so a
/// change in the numbers can be attributed to a release.
/// `test/one_version_number_test.dart` fails when they differ, and
/// `tool/build_extension.sh` refuses to pack.
const appVersion = '0.1.4';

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
  final catalog = await const LevelLoader().loadCatalog();
  // Every level is open from the first launch, on every surface (D-080).
  final progression = await ProgressionController.create(
    catalog: catalog,
    repository: LocalProgressRepository(preferences),
  );
  // What earlier builds kept for the daily accrual, which nothing reads now.
  await RetiredKeys.remove(preferences);

  // Collection is off unless an endpoint is configured at build time, so a
  // build that collects nothing is the default rather than an oversight
  // (see lib/analytics/analytics.dart), and every report says which surface
  // sent it. The Chrome extension sends nothing, `opened` included, until the
  // player allows it on the level list's card or on the About screen (D-071).
  // `openSession` decides it from the stored answer and only then sends
  // `opened`, so an extension nobody has said yes to sends nothing at all.
  // test/analytics/reporting_test.dart holds this call to that shape.
  final reporting = await Reporting.openSession(
    consent: ConsentStore(preferences),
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
