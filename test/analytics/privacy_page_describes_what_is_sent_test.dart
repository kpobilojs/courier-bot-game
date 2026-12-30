import 'dart:io';

import 'package:courier_bot/analytics/analytics.dart';
import 'package:courier_bot/game/domain/simulation.dart';
import 'package:courier_bot/persistence/retired_keys.dart';
import 'package:flutter_test/flutter_test.dart';

/// `web/legal/privacy.html` states numbers and names that live in the code.
///
/// The privacy page is the one document where a stale number is not untidy but
/// untrue in public (D-068), and it is plain HTML that no other check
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
    // The keys a removed feature wrote stay on a device until something
    // removes them, and `RetiredKeys` is that something.
    expect(RetiredKeys.names, {
      'courier_bot_first_seen_v1',
      'courier_bot_url_unlock_v1',
      'courier_bot_counts_consent_v1',
      'courier_bot_review_invitation_v1',
    });
    expect(
      page,
      contains(
        'Some earlier versions also kept the date you first opened the game, '
        'whether you had unlocked every level for testing, whether the game '
        'had asked you for a review, and your answer about the anonymous '
        'counts described below; this version erases all four when it starts.',
      ),
    );
  });

  test('the page does not describe the retired extension', () {
    // D-081: no build asks first, invites a review or runs under a store's
    // policy any more, so a sentence about one would be untrue in public.
    for (final gone in ['extension', 'Chrome', 'Web Store', 'asks you first']) {
      expect(page, isNot(contains(gone)), reason: gone);
    }
  });
}
