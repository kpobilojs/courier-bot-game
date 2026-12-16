import 'dart:io';

import 'package:courier_bot/analytics/analytics.dart';
import 'package:courier_bot/analytics/reporting.dart';
import 'package:courier_bot/game/domain/simulation.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/persistence/access_clock.dart';
import 'package:flutter_test/flutter_test.dart';

/// `web/legal/privacy.html` states numbers and names that live in the code.
///
/// The privacy page is the one document where a stale number is not untidy but
/// untrue in public (D-068, D-071), and it is plain HTML that no other check
/// reads. So what it says about the reports is held to the code that produces
/// them: every reason a run can fail, and what the count of open levels is made
/// of.
void main() {
  // The page as a reader sees it: tags dropped, every run of white space one
  // space, so a sentence can be matched however the source wraps it.
  final page = File('web/legal/privacy.html')
      .readAsStringSync()
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll(RegExp(r'\s+'), ' ');

  test('every reason a run can fail is named', () {
    // `completed` is not a failure; it is reported as `level_completed`.
    for (final outcome in SimulationOutcome.values) {
      if (outcome == SimulationOutcome.completed) {
        continue;
      }
      expect(
        page,
        contains(outcome.name),
        reason:
            'a run_failed report can carry "${outcome.name}", and the privacy '
            'page lists the reasons it can carry',
      );
    }
  });

  test('the count of open levels is described as the clock computes it', () {
    // D-071: the page tells the reader that the number is the first-day
    // allowance plus a day each, up to every level the build has -- which for
    // the demo, smaller than the allowance, is always the demo's size.
    final full = LevelCatalog.allPaths.length;
    // The demo edition bundles the starter folder and nothing else
    // (`LevelCatalog.assetPaths`).
    final demo = LevelCatalog.allPaths
        .where((path) => path.startsWith('assets/levels/starter/'))
        .length;
    expect(
      page,
      contains('is ${AccessClock.openAtFirstVisit} on the day your browser'),
    );
    expect(page, contains('plus one for each calendar day since'));
    expect(
      page,
      contains('up to every level the build has: $full in the full'),
    );
    // A copy unlocked for testing has no count to describe: it sends nothing,
    // `opened` included (`Reporting.openSession`). What the page says about
    // that is held in privacy_page_names_every_surface_test.dart.
    expect(
      page,
      contains('a copy unlocked for testing sends no reports at all'),
    );
    expect(page, isNot(contains('unlocked for testing says')));
    expect(
      page,
      contains('the demo, which has $demo levels, always says $demo'),
    );
    expect(page, contains('until it reaches $full, it is a count of days'));
  });

  test('the page says which build asks first, as the code decides it', () {
    // D-071, the owner's decision of 2026-09-17: the Chrome extension sends
    // nothing, `opened` included, unless the player allows it -- on the card
    // on the level list, or with the counts row on the About screen, which is
    // an Allow too -- and the answer is changed on the About screen. A build
    // that starts or stops asking fails here until the page says so.
    expect(
      page,
      contains(
        'The Chrome extension asks you first: it sends nothing, not even the '
        'report that the game was opened, unless you allow it, on its level '
        'list or on its About screen, and you can change your answer at any '
        'time on its About screen.',
      ),
    );
    for (final surface in ReportSurface.values) {
      expect(
        Reporting.asksFirst(surface),
        surface == ReportSurface.extension,
        reason:
            'the page says the Chrome extension, and only it, asks before it '
            'sends; ${surface.name} disagrees',
      );
    }
    // And the answer is listed with what the game keeps on the device.
    expect(
      page,
      contains(
        'in the Chrome extension your answer about the anonymous counts',
      ),
    );
  });

  test('the page carries the Limited Use statement', () {
    // The Chrome Web Store asks for an affirmative statement on a page that
    // belongs to the extension (developer.chrome.com/docs/webstore/
    // program-policies/limited-use, read 2026-09-17).
    expect(
      page,
      contains(
        'The use of information received from the Courier Bot extension '
        'adheres to the Chrome Web Store User Data Policy, including the '
        'Limited Use requirements.',
      ),
    );
  });
}
