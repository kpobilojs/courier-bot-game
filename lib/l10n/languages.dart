import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/script_fonts.dart';

/// One language the game offers, named in itself.
///
/// A picker that says "Russian" to someone who cannot read English is no
/// picker at all, so every entry is written in its own script. That also
/// means these strings are the same in all thirteen builds and never go
/// through the ARB files -- there is nothing here to translate.
class GameLanguage {
  const GameLanguage(this.code, this.name);

  /// Language subtag, matching the ARB files and [Locale.languageCode].
  final String code;

  /// The language's name in that language.
  final String name;

  Locale get locale => Locale(code);
}

/// The offered languages, in the order the picker shows them.
///
/// English first because it is the fallback every unlisted locale lands on,
/// then the rest in the order they were added: the ranking by speakers, then
/// the internet-audience additions, then German. Not sorted alphabetically --
/// there is no order that is alphabetical in thirteen scripts at once.
const gameLanguages = <GameLanguage>[
  GameLanguage('en', 'English'),
  GameLanguage('zh', '中文'),
  GameLanguage('hi', 'हिन्दी'),
  GameLanguage('es', 'Español'),
  GameLanguage('fr', 'Français'),
  GameLanguage('ar', 'العربية'),
  GameLanguage('bn', 'বাংলা'),
  GameLanguage('pt', 'Português'),
  GameLanguage('ru', 'Русский'),
  GameLanguage('ur', 'اردو'),
  GameLanguage('id', 'Bahasa Indonesia'),
  GameLanguage('ja', '日本語'),
  GameLanguage('de', 'Deutsch'),
];

/// The language the game is drawn in, when the player has chosen one.
///
/// Null means the device decides, which is what the game did before this
/// existed and what it still does until someone opens the picker. The reason
/// for the picker is the one case the device gets wrong and cannot be
/// argued with: a browser set to a language its user does not read.
///
/// There is deliberately no "back to system" entry. Every row in the picker
/// is a language written in its own script, so a player who lands somewhere
/// unreadable finds their way home by the same globe and the same list --
/// a row of translated words for "automatic" would be the one thing on that
/// screen they could not read.
class LocaleController extends ValueNotifier<Locale?> {
  LocaleController(this._preferences, {Locale? initial}) : super(initial);

  static const _storageKey = 'courier_bot_language_v1';

  final SharedPreferencesAsync _preferences;

  /// The language this device asks for, of the ones the game speaks.
  ///
  /// Only to know which face to load before the first frame; [MaterialApp]
  /// still does the real resolution, and agrees with this because both match
  /// on the language subtag alone.
  static String deviceLanguage(List<Locale> preferred) {
    for (final locale in preferred) {
      if (gameLanguages.any((l) => l.code == locale.languageCode)) {
        return locale.languageCode;
      }
    }
    return 'en';
  }

  /// Reads the stored choice, ignoring one that is no longer offered.
  static Future<LocaleController> create(
    SharedPreferencesAsync preferences,
  ) async {
    String? stored;
    try {
      stored = await preferences.getString(_storageKey);
    } catch (_) {
      // Storage can be unavailable -- a private window, a cleared profile.
      // The device's language is a fine answer; it is the default anyway.
    }
    final known = gameLanguages.any((language) => language.code == stored);
    return LocaleController(
      preferences,
      initial: known ? Locale(stored!) : null,
    );
  }

  Future<void> choose(GameLanguage language) async {
    if (value?.languageCode == language.code) {
      return;
    }
    // Before the language, not after: the faces are loaded at runtime now, and
    // flipping first would draw one frame of the new language in boxes.
    await ScriptFonts.ensureForLanguage(language.code);
    value = language.locale;
    try {
      await _preferences.setString(_storageKey, language.code);
    } catch (_) {
      // The screen has already changed language. Losing the choice at the
      // next launch is worse than not changing at all, but not by enough to
      // refuse the change the player just asked for.
    }
  }
}
