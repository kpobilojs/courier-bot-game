import 'dart:io';

import 'package:courier_bot/analytics/analytics.dart';
import 'package:flutter_test/flutter_test.dart';

/// `web/legal/privacy.html` describes what this build sends before it sends it.
///
/// D-068: a change to what is collected ships only after the privacy page says
/// so. `surface` on every report is such a change, and its disclosure is a
/// separate change (D-071) that has to merge, and be live, first. So until the
/// page names the surfaces this file fails, and a branch that sends `surface`
/// cannot pass its checks on a `master` without the disclosure. Whether that
/// disclosure's deploy has finished is still for a person to look at.
///
/// Once both are in, it holds the page to the code: a surface added to
/// [ReportSurface] fails here until the page names it.
void main() {
  final source = File('web/legal/privacy.html').readAsStringSync();
  // The page as a reader sees it: tags dropped, every run of white space one
  // space, so a sentence can be matched however the source wraps it.
  final page = source
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll(RegExp(r'\s+'), ' ');

  // A bare `contains` matcher prints the whole page when it fails; these say
  // what is missing and what to do about it.
  void expectPage(bool holds, String reason) =>
      expect(holds, isTrue, reason: reason);

  const beforeDisclosure =
      'The privacy page does not describe `surface` yet. D-068: this change '
      'merges only after the disclosure (D-071) is merged and live.';

  test('the page names every surface a report can carry', () {
    expectPage(page.contains('which kind of build sent it'), beforeDisclosure);
    for (final surface in ReportSurface.values) {
      expectPage(
        source.contains('<code>${surface.name}</code>'),
        '$beforeDisclosure Every report can carry "surface": '
        '"${surface.name}", and the page does not name it.',
      );
    }
  });
}
