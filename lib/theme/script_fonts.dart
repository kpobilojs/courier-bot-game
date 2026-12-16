import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Loads a bundled face when something is about to be drawn in its script.
///
/// The faces used to be declared in `pubspec.yaml`, which Flutter reads as
/// "fetch these before the app runs" -- all of them, in every language. An
/// English player was downloading 1.7 MB of Devanagari, Bengali, Arabic,
/// nastaliq and Han to read a screen that is entirely Latin. Measured on the
/// built site: `en-US` and `ur-PK` pulled the same 1,735 KB.
///
/// So nothing is declared and nothing is eager. The reader's own face is
/// loaded before the first frame; the rest only when a screen actually shows
/// them, which today means the language picker and nothing else.
class ScriptFonts {
  ScriptFonts._();

  static const _manifest = 'assets/fonts/faces.json';
  static const _dir = 'assets/fonts';
  static const _licenseFile = 'assets/fonts/OFL.txt';

  /// Which face draws which language. A language absent from this map is drawn
  /// by the engine's own font, which is why Latin and Cyrillic are not here.
  static const faceFor = <String, String>{
    'hi': 'Noto Sans Devanagari',
    'bn': 'Noto Sans Bengali',
    'ar': 'Noto Sans Arabic',
    // Nastaliq, not the Arabic naskh face: Urdu is written in a hanging,
    // strongly sloped style, and naskh reads to an Urdu eye about the way
    // blackletter reads to an English one.
    'ur': 'Noto Nastaliq Urdu',
    'zh': 'Noto Sans SC',
    'ja': 'Noto Sans JP',
    'ko': 'Noto Sans KR',
    'th': 'Noto Sans Thai',
  };

  /// The faces whose lines are as tall as the face says, not as Material says.
  ///
  /// Material sets every style at a fixed multiple of its size -- 1.43 for
  /// body text, 1.5 for a title -- and the screens that set their own chose
  /// 1.35. That is room for Latin, Cyrillic, Devanagari and Han. Nastaliq
  /// hangs and climbs: its face asks for 2.5 em a line, 1.9 of it above the
  /// baseline, and the words in the game reach 2.1 em above it in the regular
  /// weight. Held to 1.35 or 1.5, a second line ran up through the first, a
  /// level's name stood out over the top of its plaque, and "مرکزی" touched the
  /// top of its row. Arabic's naskh face is not here: it asks for 2.1 em it
  /// does not use, and is set like everything else.
  static const _ownLineHeight = {'Noto Nastaliq Urdu'};

  /// Whether text in [family] takes its line height from the face.
  static bool setsOwnLineHeight(String? family) =>
      _ownLineHeight.contains(family);

  /// Families already registered with the engine.
  ///
  /// A set of names, deliberately not a map of futures. Caching the future
  /// meant a later caller awaited one created in an earlier test's zone,
  /// which never completes: two picker tests hung on it. Names carry the
  /// same knowledge and belong to nobody's zone.
  static final Set<String> _loaded = {};
  static Map<String, Map<String, String>>? _files;

  /// Every family the build actually carries, from the manifest the cutter
  /// writes. Read rather than repeated here: the file names belong to
  /// `tool/l10n/pack_fonts.py`, and a second copy is a second place to forget.
  static Future<Map<String, Map<String, String>>> _read() async {
    final cached = _files;
    if (cached != null) {
      return cached;
    }
    final decoded =
        jsonDecode(await rootBundle.loadString(_manifest))
            as Map<String, Object?>;
    return _files = {
      for (final entry in decoded.entries)
        entry.key: (entry.value as Map<String, Object?>).map(
          (weight, file) => MapEntry(weight, file as String),
        ),
    };
  }

  /// Adds the faces' licence to the app's own, beside the packages' notices.
  ///
  /// Every bundled face is under the SIL Open Font License, and a cut face is
  /// still a copy of it: the licence has to travel with the files. It does, as
  /// `OFL.txt` beside them, but Flutter's generated notices only know about
  /// packages, so anything that lists the app's licences -- Flutter's own
  /// licence page among them -- would otherwise name every dependency and not
  /// the fonts on the screen.
  ///
  /// Registering reads nothing. The file and the manifest are loaded only if
  /// something asks for the licences, so startup pays for none of it.
  static void registerLicense() => LicenseRegistry.addLicense(_license);

  static Stream<LicenseEntry> _license() async* {
    final families = (await _read()).keys.toList()..sort();
    yield LicenseEntryWithLineBreaks(
      families,
      await rootBundle.loadString(_licenseFile),
    );
  }

  /// The face this language is drawn in, or null when the engine draws it.
  static String? familyForLanguage(String languageCode) =>
      faceFor[languageCode];

  /// Loads the face for [languageCode], or returns at once when the engine
  /// already draws that script.
  static Future<void> ensureForLanguage(String languageCode) {
    final family = faceFor[languageCode];
    return family == null ? Future<void>.value() : ensure(family);
  }

  /// Loads every bundled face.
  ///
  /// For the language picker, which is the one screen that shows all thirteen
  /// scripts at once. Nothing else needs this, and nothing else should call it.
  static Future<void> ensureAll() async {
    final families = await _read();
    await Future.wait(families.keys.map(ensure));
  }

  /// Loads one face, once.
  static Future<void> ensure(String family) async {
    if (_loaded.contains(family)) {
      return;
    }
    final files = (await _read())[family];
    if (files == null) {
      // A build without this face. The script then draws in whatever the
      // engine has, which is the same empty box as before -- visible, and
      // better than refusing to start.
      return;
    }
    final loader = FontLoader(family);
    for (final file in files.values) {
      loader.addFont(rootBundle.load('$_dir/$file'));
    }
    await loader.load();
    _loaded.add(family);
  }

  /// Forgets what has been loaded, for a test that needs the load to happen.
  @visibleForTesting
  static void resetForTesting() {
    _loaded.clear();
    _files = null;
  }
}
