import 'dart:io';

import 'package:courier_bot/main.dart' show appVersion;
import 'package:flutter_test/flutter_test.dart';

/// D-022 wants one version number, and this project writes it in two places.
///
/// `pubspec.yaml` is the one the builds read: Android takes its version name
/// from it. `appVersion` is the one the About screen shows and analytics stamps
/// on every event, and a Dart constant cannot read the pubspec.
///
/// Deriving one from the other would mean a code generator or a package that
/// reads the platform's version at runtime, which is more machinery than a
/// number that changes once a release. So both stay written out, and this
/// fails the moment one of them is bumped without the other -- before a
/// release's rows arrive labelled with the previous release.
void main() {
  final pubspecVersion = RegExp(
    r'^version:\s*([^+\s]+)',
    multiLine: true,
  ).firstMatch(File('pubspec.yaml').readAsStringSync())?.group(1);

  test('the pubspec version name is major.minor.patch', () {
    // The receiver accepts only dot-separated integers as a report's version
    // (`server/events.py`), so "0.2.0-rc1" would ship a build whose every
    // report is refused.
    expect(pubspecVersion, matches(RegExp(r'^\d+\.\d+\.\d+$')));
  });

  test('analytics reports the version the pubspec releases', () {
    expect(appVersion, pubspecVersion);
  });
}
