import 'dart:convert';

import 'package:courier_bot/theme/script_fonts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Every bundled face is under the SIL Open Font License, which lets the game
  // ship cut copies only if each copy carries the licence and its copyright
  // notice. Nothing else in the build would notice either going missing.
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    ScriptFonts.resetForTesting();
    // Only this licence: the binding's own collector reads the packages'
    // notices, which are not what is being tested.
    LicenseRegistry.reset();
  });

  tearDown(LicenseRegistry.reset);

  Future<Map<String, Object?>> manifest() async =>
      jsonDecode(await rootBundle.loadString('assets/fonts/faces.json'))
          as Map<String, Object?>;

  test('the licences list the Open Font License under every face', () async {
    ScriptFonts.registerLicense();

    final entries = await LicenseRegistry.licenses.toList();
    final fonts = entries.where(
      (entry) => entry.paragraphs.any(
        (paragraph) =>
            paragraph.text.contains('SIL OPEN FONT LICENSE Version 1.1'),
      ),
    );

    expect(fonts, hasLength(1));
    final families = (await manifest()).keys;
    expect(families, isNotEmpty);
    expect(
      fonts.single.packages,
      containsAll(families),
      reason: 'a face the build carries is not named in the licence entry',
    );
  });

  test('every bundled file has its copyright notice in the licence', () async {
    // Read out of each file's own name table rather than written down here: a
    // re-cut can bring a new face or a new year, and the Bengali cut already
    // says 2025 where its repository's licence says 2022.
    final licence = await rootBundle.loadString('assets/fonts/OFL.txt');

    for (final weights in (await manifest()).values) {
      for (final file in (weights! as Map<String, Object?>).values) {
        final notice = copyrightOf(await rootBundle.load('assets/fonts/$file'));
        expect(notice, isNotEmpty, reason: '$file has no copyright notice');
        expect(licence, contains(notice), reason: '$file: $notice');
      }
    }
  });
}

/// Name ID 0 of a TrueType font, from the Windows English record every bundled
/// file carries.
String copyrightOf(ByteData font) {
  final tables = font.getUint16(4);
  for (var i = 0; i < tables; i++) {
    final record = 12 + 16 * i;
    final tag = String.fromCharCodes([
      for (var c = 0; c < 4; c++) font.getUint8(record + c),
    ]);
    if (tag != 'name') continue;
    final table = font.getUint32(record + 8);
    final count = font.getUint16(table + 2);
    final strings = table + font.getUint16(table + 4);
    for (var n = 0; n < count; n++) {
      final name = table + 6 + 12 * n;
      final windows = font.getUint16(name) == 3;
      final english = font.getUint16(name + 4) == 0x409;
      if (!windows || !english || font.getUint16(name + 6) != 0) continue;
      final length = font.getUint16(name + 8);
      final start = strings + font.getUint16(name + 10);
      return String.fromCharCodes([
        for (var c = 0; c < length; c += 2) font.getUint16(start + c),
      ]);
    }
  }
  return '';
}
