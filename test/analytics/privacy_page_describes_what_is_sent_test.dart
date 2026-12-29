import 'dart:io';

import 'package:courier_bot/analytics/analytics.dart';
import 'package:courier_bot/analytics/reporting.dart';
import 'package:courier_bot/game/domain/simulation.dart';
import 'package:courier_bot/persistence/retired_keys.dart';
import 'package:flutter_test/flutter_test.dart';

/// `web/legal/privacy.html` states numbers and names that live in the code.
///
/// The privacy page is the one document where a stale number is not untidy but
/// untrue in public (D-068, D-071), and it is plain HTML that no other check
/// reads. So what it says about the reports is held to the code that produces
/// them: every reason a run can fail, and that `opened` carries nothing.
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

  test('opened is described as carrying nothing of its own', () {
    // D-080: every level is open from the first launch, so `opened` no longer
    // carries a count of open levels, and with it went the one thing that
    // grouped reports by the day a browser first opened the game.
    expect(GameEvents.opened().properties, isEmpty);
    expect(page, contains('the game was opened — with nothing of its own;'));
    for (final gone in [
      'how many levels are open',
      'calendar',
      'count of days',
      'first days',
    ]) {
      expect(page, isNot(contains(gone)), reason: gone);
    }
  });

  test('the page names what earlier versions kept, and says it is erased', () {
    // The keys the daily accrual wrote stay on a device until something
    // removes them, and `RetiredKeys` is that something.
    expect(RetiredKeys.names, {
      'courier_bot_first_seen_v1',
      'courier_bot_url_unlock_v1',
    });
    expect(
      page,
      contains(
        'Earlier versions also kept the date you first opened the game and, '
        'on the website, whether you had unlocked every level for testing; '
        'the game erases both the next time it starts.',
      ),
    );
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
