import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:courier_bot/l10n/languages.dart';
import 'package:courier_bot/theme/script_fonts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    // rootBundle, for the face the chosen language is drawn in.
    TestWidgetsFlutterBinding.ensureInitialized();
    ScriptFonts.resetForTesting();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('with nothing stored the device still decides', () async {
    final controller = await LocaleController.create(SharedPreferencesAsync());

    expect(controller.value, isNull);
  });

  test('a chosen language comes back on the next launch', () async {
    final preferences = SharedPreferencesAsync();
    final first = await LocaleController.create(preferences);

    await first.choose(gameLanguages.firstWhere((l) => l.code == 'de'));

    final second = await LocaleController.create(preferences);
    expect(second.value, const Locale('de'));
  });

  test('a stored language the game no longer offers is ignored', () async {
    final preferences = SharedPreferencesAsync();
    // Not a locale the game speaks: a build that drops a language must not
    // leave its old players staring at a screen it can no longer draw.
    await preferences.setString('courier_bot_language_v1', 'eo');

    final controller = await LocaleController.create(preferences);

    expect(controller.value, isNull);
  });

  test('the language does not change before the face that draws it', () async {
    // Fonts are loaded at runtime rather than declared (D-067), so the moment
    // the locale flips is the moment the screen is redrawn -- and if the face
    // has not arrived the redraw is a screen of empty boxes.
    final controller = LocaleController(SharedPreferencesAsync());
    var notifications = 0;
    controller.addListener(() => notifications++);

    final choosing = controller.choose(
      gameLanguages.firstWhere((l) => l.code == 'ja'),
    );

    expect(controller.value, isNull, reason: 'the face is still loading');
    expect(notifications, 0);

    await choosing;

    expect(controller.value, const Locale('ja'));
    expect(notifications, 1);
  });

  test('a language the engine already draws waits for nothing', () async {
    // German is Latin: there is no face to fetch, so the screen changes on
    // the same turn of the loop rather than a frame later.
    final controller = LocaleController(SharedPreferencesAsync());

    await controller.choose(gameLanguages.firstWhere((l) => l.code == 'de'));

    expect(controller.value, const Locale('de'));
    expect(ScriptFonts.familyForLanguage('de'), isNull);
  });

  test('every offered language is one the game is translated into', () {
    final supported = AppLocalizations.supportedLocales
        .map((locale) => locale.languageCode)
        .toSet();

    expect(
      gameLanguages.map((language) => language.code).toSet(),
      supported,
      reason: 'the picker and the ARB files must name the same languages',
    );
  });

  test('each language is named in its own language, never in English', () {
    // The list a player reads when the screen is in a script they do not
    // know. If any row said "Japanese" it would be useless to the one person
    // the picker exists for.
    const inTheirOwn = {
      'zh': '中文',
      'hi': 'हिन्दी',
      'ar': 'العربية',
      'bn': 'বাংলা',
      'ru': 'Русский',
      'ur': 'اردو',
      'ja': '日本語',
      'de': 'Deutsch',
      'fr': 'Français',
      'es': 'Español',
    };

    for (final entry in inTheirOwn.entries) {
      final language = gameLanguages.firstWhere((l) => l.code == entry.key);
      expect(language.name, entry.value);
    }
  });
}
