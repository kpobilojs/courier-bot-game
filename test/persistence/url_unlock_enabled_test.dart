@TestOn('vm')
library;

import 'package:courier_bot/analytics/analytics.dart';
import 'package:courier_bot/analytics/consent.dart';
import 'package:courier_bot/analytics/http_analytics.dart';
import 'package:courier_bot/analytics/reporting.dart';
import 'package:courier_bot/persistence/access_clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// The other half of the URL unlock: what a build that *did* opt in does.
///
/// `bool.fromEnvironment` is resolved at compile time, so this file only says
/// anything when the suite is compiled with the flag on. CI runs it that way in
/// a second pass — see the "Test the unlockable build" step — and the ordinary
/// `flutter test` run skips it rather than passing vacuously.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('?open=all opens the catalogue and is remembered', () async {
    final clock = AccessClock(SharedPreferencesAsync());
    final day = DateTime(2026, 9, 4);

    expect(
      await clock.unlockedCount(
        total: 42,
        now: day,
        request: 'https://example.test/courier-bot/?open=all',
      ),
      42,
    );
    expect(
      await clock.unlockedCount(total: 42, now: day),
      42,
      reason: 'a reload must not need the parameter typed again',
    );
  }, skip: AccessClock.urlUnlock ? false : 'built without COURIER_URL_UNLOCK');

  test('?open=days hands the calendar back', () async {
    final clock = AccessClock(SharedPreferencesAsync());
    final day = DateTime(2026, 9, 4);

    await clock.unlockedCount(
      total: 42,
      now: day,
      request: 'https://example.test/courier-bot/?open=all',
    );

    expect(
      await clock.unlockedCount(
        total: 42,
        now: day,
        request: 'https://example.test/courier-bot/?open=days',
      ),
      AccessClock.openAtFirstVisit,
      reason: 'a tester still has to be able to see what a new player meets',
    );
    expect(await clock.unlockedCount(total: 42, now: day), 25);
  }, skip: AccessClock.urlUnlock ? false : 'built without COURIER_URL_UNLOCK');

  test(
    '?open=all sends no reports, on a reload too, until ?open=days',
    () async {
      final clock = AccessClock(SharedPreferencesAsync());
      final day = DateTime(2026, 9, 4);

      final unlocked = await clock.resolve(
        total: 42,
        now: day,
        request: 'https://example.test/courier-bot/?open=all',
      );
      expect(unlocked.calendarSkipped, isTrue);
      expect(
        await _sessionSends(unlocked),
        isEmpty,
        reason:
            'a tester with every level open is not a player, and not even '
            '`opened` may be counted as one',
      );

      final reloaded = await clock.resolve(total: 42, now: day);
      expect(reloaded.calendarSkipped, isTrue);
      expect(
        await _sessionSends(reloaded),
        isEmpty,
        reason: 'the unlock is remembered, and so is the silence',
      );

      final calendar = await clock.resolve(
        total: 42,
        now: day,
        request: 'https://example.test/courier-bot/?open=days',
      );
      expect(calendar.calendarSkipped, isFalse);
      expect(calendar.unlocked, AccessClock.openAtFirstVisit);
      expect(
        await _sessionSends(calendar),
        hasLength(2),
        reason: 'with the calendar back, the session reports like a player',
      );
    },
    skip: AccessClock.urlUnlock ? false : 'built without COURIER_URL_UNLOCK',
  );

  test(
    'a browser that never typed the parameter reports on the test site',
    () async {
      final clock = AccessClock(SharedPreferencesAsync());

      final access = await clock.resolve(
        total: 42,
        now: DateTime(2026, 9, 4),
        request: 'https://example.test/courier-bot/',
      );
      expect(access.calendarSkipped, isFalse);
      expect(await _sessionSends(access), hasLength(2));
    },
    skip: AccessClock.urlUnlock ? false : 'built without COURIER_URL_UNLOCK',
  );
}

/// The events a session sends from opening the game to starting a level, as
/// `main` and the level screen send them.
Future<List<String>> _sessionSends(Access access) async {
  final client = _RecordingClient();
  final session = await Reporting.openSession(
    access: access,
    consent: ConsentStore(SharedPreferencesAsync()),
    edition: 'full',
    version: '0.1.0',
    endpoint: 'https://example.invalid/e',
    surface: 'web',
    client: client,
  );
  session.analytics.send(GameEvents.levelStarted('starter-040'));
  await Future<void>.delayed(Duration.zero);
  return client.sent;
}

class _RecordingClient implements Client {
  final sent = <String>[];

  @override
  Future<void> post(String url, String body) async {
    sent.add(body);
  }
}
