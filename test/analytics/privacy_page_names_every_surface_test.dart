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
/// [ReportSurface] fails here until the page names it, and so does a page that
/// goes back to saying an unlocked copy reports.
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

  test('the page says a copy unlocked for testing sends nothing', () {
    // A session that skipped the calendar sends no report at all, `opened`
    // included (`Reporting.openSession`). D-071's page, written before that was
    // true, says such a copy's `opened` "says 50 from the start", and D-071
    // leaves the silence to be added "on the day it becomes true". This change
    // was that day: rebased onto the disclosure, it changed that clause to this
    // one, and the expectation that pinned it in
    // privacy_page_describes_what_is_sent_test.dart, in the same commit. The
    // page is in `build/web`, deployed by the same run as the game, so it
    // cannot arrive before the build it describes. What the code does is held
    // in reporting_test.dart and url_unlock_enabled_test.dart.
    expectPage(
      !page.contains('unlocked for testing says'),
      'The page says a copy unlocked for testing reports a count, and it sends '
      'nothing. Replace that clause with "a copy unlocked for testing sends no '
      'reports at all", and update the expectation that pins it in '
      'privacy_page_describes_what_is_sent_test.dart, in the same commit.',
    );
    expectPage(
      page.contains('a copy unlocked for testing sends no reports at all'),
      '$beforeDisclosure Once it is in, the page has to say that "a copy '
      'unlocked for testing sends no reports at all".',
    );
  });
}
