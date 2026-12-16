import 'dart:convert';

import 'package:courier_bot/analytics/analytics.dart';
import 'package:courier_bot/analytics/consent.dart';
import 'package:courier_bot/analytics/http_analytics.dart';
import 'package:courier_bot/analytics/reporting.dart';
import 'package:courier_bot/persistence/access_clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _RecordingClient implements Client {
  final sent = <String>[];

  @override
  Future<void> post(String url, String body) async {
    sent.add(body);
  }
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('the opening set is open on the first day', () async {
    final clock = AccessClock(SharedPreferencesAsync());

    expect(
      await clock.unlockedCount(total: 100, now: DateTime(2026, 9, 2)),
      AccessClock.openAtFirstVisit,
    );
  });

  test('one more per calendar day, whether or not anyone came back', () async {
    final clock = AccessClock(SharedPreferencesAsync());
    final first = DateTime(2026, 9, 2, 23, 50);

    await clock.unlockedCount(total: 100, now: first);

    expect(
      await clock.unlockedCount(total: 100, now: DateTime(2026, 9, 3, 0, 5)),
      AccessClock.openAtFirstVisit + 1,
      reason:
          'First playing at 23:50 should give a new level ten minutes '
          'later, not a day later.',
    );
    expect(
      await clock.unlockedCount(total: 100, now: DateTime(2026, 9, 9)),
      AccessClock.openAtFirstVisit + 7,
      reason:
          'Someone back after a week finds seven waiting, which is the '
          'reason to come back at all.',
    );
  });

  test('the ceiling is the catalogue, not a number in the code', () async {
    final clock = AccessClock(SharedPreferencesAsync());
    await clock.unlockedCount(total: 27, now: DateTime(2026, 9, 2));

    expect(await clock.unlockedCount(total: 27, now: DateTime(2027, 9, 2)), 27);
  });

  test('the development flag is off unless somebody types it', () {
    expect(
      AccessClock.openEverything,
      isFalse,
      reason:
          'A shipped build must accrue; opening everything is a switch '
          'for playing the game while building it.',
    );
  });

  test('the URL unlock is off unless the build asked for it', () async {
    // A build-time switch guarding a runtime one. The web test site is built
    // with it so a tester can skip the calendar and reach level 40 today; the
    // extension is not, and this is the half that has to hold there — a
    // published build must ignore the parameter entirely, whoever types it.
    expect(AccessClock.urlUnlock, isFalse);

    final clock = AccessClock(SharedPreferencesAsync());

    expect(
      await clock.unlockedCount(
        total: 42,
        now: DateTime(2026, 9, 4),
        request: 'https://example.test/courier-bot/?open=all',
      ),
      AccessClock.openAtFirstVisit,
    );
  });

  test('the calendar decides, so a session reports as it always has', () async {
    // What every player's session looks like, on the site and in the
    // extension: nothing about the testing switches may silence it. The
    // extension asks first (D-071), so this is one whose player said Allow;
    // what it sends before that is held in reporting_test.dart.
    final clock = AccessClock(SharedPreferencesAsync());
    final client = _RecordingClient();
    final consent = ConsentStore(SharedPreferencesAsync());
    await consent.write(ConsentChoice.allowed);

    for (final request in [
      null,
      'https://example.test/courier-bot/',
      // Ignored by a build without COURIER_URL_UNLOCK, which is what the
      // extension is. The half that is honoured is in
      // url_unlock_enabled_test.dart.
      'https://example.test/courier-bot/?open=all',
    ]) {
      final access = await clock.resolve(
        total: 42,
        now: DateTime(2026, 9, 4),
        request: request,
      );
      expect(access.unlocked, AccessClock.openAtFirstVisit);
      expect(access.calendarSkipped, isFalse, reason: request);

      client.sent.clear();
      await Reporting.openSession(
        access: access,
        consent: consent,
        edition: 'full',
        version: '0.1.0',
        endpoint: 'https://example.invalid/e',
        surface: 'extension',
        client: client,
      );
      await Future<void>.delayed(Duration.zero);

      expect(client.sent, hasLength(1), reason: request);
      expect(jsonDecode(client.sent.single), {
        'event': 'opened',
        'edition': 'full',
        'levels_open': AccessClock.openAtFirstVisit,
        'version': '0.1.0',
        'surface': 'extension',
      });
    }
  });

  test(
    'a surface whose own rule is the whole catalogue reports all the same',
    () async {
      // itch.io (D-078). `?open=all` opens the same fifty levels and silences
      // the session, because that is somebody reviewing the game. This is the
      // opposite case and the only reason the surface exists: everything is open
      // because the surface says so, the player is a player, and the report is
      // the point. The invariant that dies here is `unlocked == total` implying
      // silence.
      final clock = AccessClock(SharedPreferencesAsync());
      final client = _RecordingClient();

      final access = await clock.resolve(
        total: 50,
        now: DateTime(2026, 10, 9),
        calendarApplies: false,
      );
      expect(access.unlocked, 50);
      expect(access.calendarSkipped, isFalse);

      final session = await Reporting.openSession(
        access: access,
        consent: ConsentStore(SharedPreferencesAsync()),
        edition: 'full',
        version: '0.1.3',
        endpoint: 'https://example.invalid/e',
        surface: ReportSurface.itch.name,
        client: client,
      );
      await Future<void>.delayed(Duration.zero);

      // Like the website and unlike the extension, it does not ask.
      expect(session.consent, isNull);
      expect(client.sent, hasLength(1));
      expect(jsonDecode(client.sent.single), {
        'event': 'opened',
        'edition': 'full',
        // Always the catalogue, never a count of days, so the day cohorts of
        // D-071 do not exist on this surface. The privacy page says so.
        'levels_open': 50,
        'version': '0.1.3',
        'surface': 'itch',
      });
    },
  );

  test('the calendar still decides on every other surface', () async {
    // The default, so that a caller who says nothing gets the accrual: the
    // flag has to be passed to turn it off, and only `main` passes it.
    final clock = AccessClock(SharedPreferencesAsync());

    expect(
      (await clock.resolve(total: 50, now: DateTime(2026, 10, 9))).unlocked,
      AccessClock.openAtFirstVisit,
    );
    for (final surface in ReportSurface.values) {
      if (!Reporting.calendarApplies(surface)) continue;
      final access = await clock.resolve(
        total: 50,
        now: DateTime(2026, 10, 9),
        calendarApplies: Reporting.calendarApplies(surface),
      );
      expect(
        access.unlocked,
        AccessClock.openAtFirstVisit,
        reason: surface.name,
      );
      expect(access.calendarSkipped, isFalse, reason: surface.name);
    }
  });

  test('a request without the parameter is just a request', () async {
    final clock = AccessClock(SharedPreferencesAsync());

    expect(
      await clock.unlockedCount(
        total: 42,
        now: DateTime(2026, 9, 4),
        request: 'https://example.test/courier-bot/',
      ),
      AccessClock.openAtFirstVisit,
    );
  });

  test('a clock moved backwards never closes a level again', () async {
    final clock = AccessClock(SharedPreferencesAsync());
    await clock.unlockedCount(total: 100, now: DateTime(2026, 9, 10));

    expect(
      await clock.unlockedCount(total: 100, now: DateTime(2026, 9, 1)),
      AccessClock.openAtFirstVisit,
    );
  });
}
