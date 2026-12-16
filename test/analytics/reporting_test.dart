import 'dart:convert';
import 'dart:io';

import 'package:courier_bot/analytics/analytics.dart';
import 'package:courier_bot/analytics/consent.dart';
import 'package:courier_bot/analytics/http_analytics.dart';
import 'package:courier_bot/analytics/reporting.dart';
import 'package:courier_bot/persistence/access_clock.dart';
import 'package:flutter/foundation.dart';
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

  /// What was sent, decoded, in order.
  Future<List<Map<String, Object?>>> reports() async {
    await Future<void>.delayed(Duration.zero);
    return [for (final body in sent) jsonDecode(body) as Map<String, Object?>];
  }

  Future<List<Object?>> events() async => [
    for (final report in await reports()) report['event'],
  ];
}

const _endpoint = 'https://example.invalid/e';

/// A player's first day: the calendar decided, and 25 levels are open.
const _player = Access(unlocked: 25, calendarSkipped: false);

/// A tester with `?open=all` in force: every level open, by a switch.
const _tester = Access(unlocked: 50, calendarSkipped: true);

/// A session opened as `main` opens it: one launch of the game.
Future<ReportingSession> _open(
  _RecordingClient client, {
  Access access = _player,
  String endpoint = _endpoint,
  String surface = 'web',
}) => Reporting.openSession(
  access: access,
  consent: ConsentStore(SharedPreferencesAsync()),
  edition: 'full',
  version: '0.1.0',
  endpoint: endpoint,
  surface: surface,
  client: client,
);

/// Everything a player does on one level: starts it, fails a run, finishes it.
void _playOneLevel(ReportingSession session) => session.analytics
  ..send(GameEvents.levelStarted('starter-001'))
  ..send(GameEvents.runFailed('starter-001', 'blocked'))
  ..send(GameEvents.levelCompleted('starter-001', commands: 5, par: 5));

/// What a session sends when it opens the game, as `main` opens it, and plays
/// one level. In a build that asks, nobody has answered.
Future<List<Map<String, Object?>>> _openAndPlayOneLevel({
  required Access access,
  String endpoint = _endpoint,
  String surface = 'web',
}) async {
  final client = _RecordingClient();
  _playOneLevel(
    await _open(client, access: access, endpoint: endpoint, surface: surface),
  );
  return client.reports();
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('a build told nothing reports as the platform it was built for', () {
    // The ordinary test run is compiled without COURIER_SURFACE, like a local
    // build, and runs on the VM, where the default is `android`; a web build
    // told nothing is `web`. The builds that report pass it anyway
    // (tool/build_extension.sh, tool/build_itch.sh).
    expect(Reporting.surface, kIsWeb ? 'web' : 'android');
    expect(
      Reporting.surfaceNamed(Reporting.surface),
      kIsWeb ? ReportSurface.web : ReportSurface.android,
    );
  });

  test('only the extension asks first', () {
    // D-071, the owner's decision of 2026-09-17. Android does not ask yet;
    // the build that has to changes its arm in `asksFirst`.
    expect(
      {
        for (final surface in ReportSurface.values)
          surface: Reporting.asksFirst(surface),
      },
      {
        ReportSurface.web: false,
        ReportSurface.extension: true,
        ReportSurface.android: false,
        ReportSurface.itch: false,
      },
    );
  });

  test('the calendar decides every surface but itch', () {
    // D-078. On itch.io the whole catalogue is open from the first minute,
    // because that surface is a page opened once from a link rather than a
    // copy somebody comes back to. It is the surface's own rule and not a
    // testing switch, so such a session still reports; the half that says so
    // is in access_clock_test.dart.
    expect(
      {
        for (final surface in ReportSurface.values)
          surface: Reporting.calendarApplies(surface),
      },
      {
        ReportSurface.web: true,
        ReportSurface.extension: true,
        ReportSurface.android: true,
        ReportSurface.itch: false,
      },
    );
  });

  test('no endpoint means nothing is sent, whatever the surface', () async {
    for (final surface in ReportSurface.values) {
      final client = _RecordingClient();
      final session = await _open(client, endpoint: '', surface: surface.name);
      await session.consent?.allow();
      _playOneLevel(session);
      expect(await client.reports(), isEmpty, reason: surface.name);
    }
  });

  test('a session that does not ask sends opened first, and every event with '
      'its surface', () async {
    for (final surface in ReportSurface.values.where(
      (surface) => !Reporting.asksFirst(surface),
    )) {
      final sent = await _openAndPlayOneLevel(
        access: _player,
        surface: surface.name,
      );
      expect(sent.map((e) => e['event']), [
        'opened',
        'level_started',
        'run_failed',
        'level_completed',
      ]);
      expect(sent.first, {
        'event': 'opened',
        'edition': 'full',
        'levels_open': 25,
        'version': '0.1.0',
        'surface': surface.name,
      });
      for (final payload in sent) {
        expect(payload['surface'], surface.name);
      }
    }
  });

  test('the website sends opened as it opens, and has no consent to show or '
      'change', () async {
    // "Exactly as today": `main` awaits `openSession` before `runApp`, and a
    // build that does not ask has sent `opened` by the time it returns, with
    // nothing pressed and nothing read from the device.
    final client = _RecordingClient();
    final session = await _open(client, surface: 'web');
    expect(session.consent, isNull);
    expect(await client.events(), ['opened']);
  });

  test('a build that does not ask never reads or writes the answer', () async {
    final storage = _Watched();
    SharedPreferencesAsyncPlatform.instance = storage;
    for (final surface in ['web', 'android', 'Web', '']) {
      await _openAndPlayOneLevel(access: _player, surface: surface);
    }
    expect(storage.touched, isEmpty);
  });

  group('the extension', () {
    test('sends nothing before an answer, opened included', () async {
      final client = _RecordingClient();
      final session = await _open(client, surface: 'extension');
      expect(session.consent!.value, ConsentChoice.unasked);

      _playOneLevel(session);
      _playOneLevel(session);
      expect(await client.reports(), isEmpty);
    });

    test('sends opened once on Allow, and then reports normally', () async {
      final client = _RecordingClient();
      final session = await _open(client, surface: 'extension');
      // Played before the answer: dropped, not queued.
      _playOneLevel(session);

      await session.consent!.allow();
      expect(await client.reports(), [
        {
          'event': 'opened',
          'edition': 'full',
          'levels_open': 25,
          'version': '0.1.0',
          'surface': 'extension',
        },
      ]);

      _playOneLevel(session);
      await session.consent!.allow();
      expect(await client.events(), [
        'opened',
        'level_started',
        'run_failed',
        'level_completed',
      ]);
      for (final report in await client.reports()) {
        expect(report['surface'], 'extension');
      }
    });

    test('sends nothing, ever, after No thanks', () async {
      final client = _RecordingClient();
      final session = await _open(client, surface: 'extension');

      await session.consent!.decline();
      expect(session.consent!.value, ConsentChoice.declined);
      _playOneLevel(session);
      _playOneLevel(session);
      expect(await client.reports(), isEmpty);
    });

    test('keeps the answer across a restart', () async {
      // Allow in one launch: the next sends opened as it opens, and asks
      // nothing.
      var client = _RecordingClient();
      await (await _open(client, surface: 'extension')).consent!.allow();

      client = _RecordingClient();
      var session = await _open(client, surface: 'extension');
      expect(session.consent!.value, ConsentChoice.allowed);
      expect(await client.events(), ['opened']);
      _playOneLevel(session);
      expect(await client.events(), hasLength(4));

      // No thanks in one launch: the next sends nothing and asks nothing.
      await session.consent!.decline();
      client = _RecordingClient();
      session = await _open(client, surface: 'extension');
      expect(session.consent!.value, ConsentChoice.declined);
      _playOneLevel(session);
      expect(await client.reports(), isEmpty);
    });

    test('turned on later, sends opened then; turned off and on again, does '
        'not send it twice', () async {
      final client = _RecordingClient();
      final session = await _open(client, surface: 'extension');
      final consent = session.consent!;
      await consent.decline();
      _playOneLevel(session);
      expect(await client.reports(), isEmpty);

      // The About screen's row, pressed.
      await consent.allow();
      expect(await client.events(), ['opened']);
      await consent.decline();
      _playOneLevel(session);
      await consent.allow();
      session.analytics.send(GameEvents.levelStarted('starter-002'));
      expect(await client.events(), ['opened', 'level_started']);
    });

    test('an answer the device cannot give back asks again', () async {
      // Something this build never wrote, and storage that fails outright:
      // both are no answer, so nothing is sent until the player gives one.
      await SharedPreferencesAsync().setString(ConsentStore.key, 'yes');
      var client = _RecordingClient();
      var session = await _open(client, surface: 'extension');
      expect(session.consent!.value, ConsentChoice.unasked);
      _playOneLevel(session);
      expect(await client.reports(), isEmpty);

      SharedPreferencesAsyncPlatform.instance = _Watched();
      client = _RecordingClient();
      session = await _open(client, surface: 'extension');
      expect(session.consent!.value, ConsentChoice.unasked);
      _playOneLevel(session);
      expect(await client.reports(), isEmpty);

      // An Allow that cannot be kept still holds for the session that gave
      // it, and the next launch asks again.
      await session.consent!.allow();
      expect(await client.events(), ['opened']);
      expect(
        await ConsentStore(SharedPreferencesAsync()).read(),
        ConsentChoice.unasked,
      );
    });

    test('keeps the last of two quick answers', () async {
      final session = await _open(_RecordingClient(), surface: 'extension');
      final consent = session.consent!;
      await Future.wait([consent.allow(), consent.decline()]);
      expect(
        await ConsentStore(SharedPreferencesAsync()).read(),
        ConsentChoice.declined,
      );
      await Future.wait([consent.decline(), consent.allow()]);
      expect(
        await ConsentStore(SharedPreferencesAsync()).read(),
        ConsentChoice.allowed,
      );
    });
  });

  test('a surface the receiver would refuse reports nothing', () async {
    // Not a guess at the nearest surface: a report the receiver refuses is
    // lost anyway, and one filed under the wrong surface is worse than lost.
    for (final name in [
      '',
      'Web',
      'WEB',
      ' web',
      'web ',
      'chrome',
      'extensions',
      'ios',
      'android\n',
    ]) {
      expect(Reporting.surfaceNamed(name), isNull, reason: name);
      expect(
        await _openAndPlayOneLevel(access: _player, surface: name),
        isEmpty,
        reason: name,
      );
    }
  });

  test(
    'a session that skipped the calendar sends nothing, opened included',
    () async {
      for (final surface in ReportSurface.values) {
        final client = _RecordingClient();
        final session = await _open(
          client,
          access: _tester,
          surface: surface.name,
        );
        // An Allow does not undo it.
        await session.consent?.allow();
        _playOneLevel(session);
        expect(await client.reports(), isEmpty, reason: surface.name);
      }
    },
  );

  test('nothing in lib/ reaches the network except through the gate', () {
    // The gate is only worth something if it is the only way out. The client
    // is built in one place, `Reporting._decide`, and what that returns is
    // handed straight to the gate; nothing else imports the HTTP package.
    const client = 'lib/analytics/http_analytics.dart';
    final built = <String>[];
    final posts = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) {
        continue;
      }
      final path = _normal(file.path);
      final source = file.readAsStringSync();
      // The class's own file declares its constructor, and builds none.
      if (path != client && source.contains('HttpAnalytics(')) {
        built.add(path);
      }
      if (source.contains('package:http/')) {
        posts.add(path);
      }
    }
    expect(built, ['lib/analytics/reporting.dart']);
    expect(posts, [client]);

    final reporting = File('lib/analytics/reporting.dart').readAsStringSync();
    expect('HttpAnalytics('.allMatches(reporting), hasLength(1));
    expect(
      RegExp(r'_ConsentGate\(\s*reports,').allMatches(reporting),
      hasLength(1),
      reason: 'what _decide returns goes to the gate',
    );
    expect('.send('.allMatches(reporting), hasLength(2));
  });

  test('main opens the session with the access the clock resolved and the '
      'stored answer', () {
    // No test runs `main`, so the lines that link the unlock and the answer
    // to the silence are read here instead: a `calendarSkipped: false` typed
    // into it, an Allow built beside it, an `opened` sent next to it or a
    // client built around it would otherwise pass every test above.
    final source = File('lib/main.dart').readAsStringSync();

    expect(
      RegExp(
        r'final access = await AccessClock\(\s*preferences,?\s*\)'
        r'\.resolve\(',
      ).allMatches(source),
      hasLength(1),
    );
    expect(
      RegExp(
        r'final reporting = await Reporting\.openSession\(\s*access: access,'
        r'\s*consent: ConsentStore\(preferences\),',
      ).allMatches(source),
      hasLength(1),
    );
    // And that what the clock is told comes from the build's surface rather
    // than from a literal: a `calendarApplies: false` typed here would open
    // the whole catalogue on the website and in the extension.
    expect(
      RegExp(
        r'final surface = Reporting\.surfaceNamed\(Reporting\.surface\);',
      ).allMatches(source),
      hasLength(1),
    );
    expect(
      RegExp(
        r'calendarApplies: surface == null \|\| '
        r'Reporting\.calendarApplies\(surface\),',
      ).allMatches(source),
      hasLength(1),
    );
    expect('Reporting.openSession('.allMatches(source), hasLength(1));
    expect('analytics: reporting.analytics,'.allMatches(source), hasLength(1));
    expect('consent: reporting.consent,'.allMatches(source), hasLength(1));
    for (final bypass in [
      'GameEvents.',
      'HttpAnalytics(',
      'NoAnalytics(',
      'Access(',
      'calendarSkipped',
      'AnalyticsConsent(',
      'ConsentChoice.',
      '.allow(',
      'surface:',
      'endpoint:',
      'client:',
    ]) {
      expect(source, isNot(contains(bypass)), reason: 'lib/main.dart');
    }
  });
}

String _normal(String path) => path.replaceAll(r'\', '/');

/// Storage that records every call and fails it, as a private window or a
/// cleared profile can.
final class _Watched extends SharedPreferencesAsyncPlatform {
  final touched = <Symbol>[];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    touched.add(invocation.memberName);
    return Future<Never>.error(StateError('storage is unavailable'));
  }
}
