import 'dart:convert';
import 'dart:io';

import 'package:courier_bot/main.dart' show appVersion;
import 'package:flutter_test/flutter_test.dart';

/// D-022 wants one version number, and this project writes it in three places.
///
/// `pubspec.yaml` is the one the builds read: Android takes its version name
/// from it and `tool/build_extension.sh` copies it into the packed manifest.
/// `appVersion` is the one analytics stamps on every event, and a Dart constant
/// cannot read the pubspec. `extension/manifest.json` is overwritten by the
/// packer, but it is still a number a person edits and a reader believes.
///
/// Deriving all three from one would mean a code generator or a package that
/// reads the platform's version at runtime, which is more machinery than a
/// number that changes once a release. So they stay written out, and this
/// fails the moment one of them is bumped without the others -- before a
/// release's rows arrive labelled with the previous release.
void main() {
  final pubspecVersion = RegExp(
    r'^version:\s*([^+\s]+)',
    multiLine: true,
  ).firstMatch(File('pubspec.yaml').readAsStringSync())?.group(1);

  test('the pubspec version name is major.minor.patch', () {
    // The packer copies it into the extension manifest, and Chrome accepts
    // only dot-separated integers there, so "0.2.0-rc1" would pack a bundle
    // the store rejects.
    expect(pubspecVersion, matches(RegExp(r'^\d+\.\d+\.\d+$')));
  });

  test('analytics reports the version the pubspec releases', () {
    expect(appVersion, pubspecVersion);
  });

  test('the extension manifest source carries the same number', () {
    final manifest =
        jsonDecode(File('extension/manifest.json').readAsStringSync())
            as Map<String, Object?>;
    expect(manifest['version'], pubspecVersion);
  });
}
