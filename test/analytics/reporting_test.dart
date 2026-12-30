import 'dart:convert';
import 'dart:io';

import 'package:courier_bot/analytics/analytics.dart';
import 'package:courier_bot/analytics/http_analytics.dart';
import 'package:courier_bot/analytics/reporting.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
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

/// A session opened as `main` opens it: one launch of the game.
Analytics _open(
  _RecordingClient client, {
  String endpoint = _endpoint,
  String surface = 'web',
}) => Reporting.openSession(
  version: '0.1.0',
  endpoint: endpoint,
  surface: surface,
  client: client,
);

/// Everything a player does on one level: starts it, fails a run, finishes it.
void _playOneLevel(Analytics analytics) => analytics
  ..send(GameEvents.levelStarted('starter-001'))
  ..send(GameEvents.runFailed('starter-001', 'blocked'))
  ..send(GameEvents.levelCompleted('starter-001', commands: 5, par: 5));

/// What a session sends when it opens the game, as `main` opens it, and plays
/// one level.
Future<List<Map<String, Object?>>> _openAndPlayOneLevel({
  String endpoint = _endpoint,
  String surface = 'web',
}) async {
  final client = _RecordingClient();
  _playOneLevel(_open(client, endpoint: endpoint, surface: surface));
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
    // (.github/workflows/deploy-web.yml, tool/build_itch.sh).
    expect(Reporting.surface, kIsWeb ? 'web' : 'android');
    expect(
      Reporting.surfaceNamed(Reporting.surface),
      kIsWeb ? ReportSurface.web : ReportSurface.android,
    );
  });

  test('no endpoint means nothing is sent, whatever the surface', () async {
    for (final surface in ReportSurface.values) {
      final client = _RecordingClient();
      _playOneLevel(_open(client, endpoint: '', surface: surface.name));
      expect(await client.reports(), isEmpty, reason: surface.name);
    }
  });

  test(
    'a session sends opened first, and every event with its surface',
    () async {
      for (final surface in ReportSurface.values) {
        final sent = await _openAndPlayOneLevel(surface: surface.name);
        expect(sent.map((e) => e['event']), [
          'opened',
          'level_started',
          'run_failed',
          'level_completed',
        ]);
        // Every level is open from the first launch (D-080), so `opened` says
        // that the game was opened and nothing else.
        expect(sent.first, {
          'event': 'opened',
          'version': '0.1.0',
          'surface': surface.name,
        });
        for (final payload in sent) {
          expect(payload['surface'], surface.name);
        }
      }
    },
  );

  test('opened goes once, as the session opens', () async {
    // `main` opens the session before `runApp`, and nothing has been pressed
    // by then.
    final client = _RecordingClient();
    _open(client, surface: 'web');
    expect(await client.events(), ['opened']);
  });

  test('opening a session reads and writes nothing on the device', () async {
    final storage = _Watched();
    SharedPreferencesAsyncPlatform.instance = storage;
    for (final surface in ['web', 'android', 'itch', 'Web', '']) {
      await _openAndPlayOneLevel(surface: surface);
    }
    expect(storage.touched, isEmpty);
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
      'extension',
      'webs',
      'ios',
      'android\n',
    ]) {
      expect(Reporting.surfaceNamed(name), isNull, reason: name);
      expect(await _openAndPlayOneLevel(surface: name), isEmpty, reason: name);
    }
  });

  test('nothing in lib/ reaches the network except through Reporting', () {
    // The decision is only worth something if it is the only way out. The
    // client is built in one place, `Reporting._decide`, and nothing else
    // imports the HTTP package.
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
    // `opened`, once, and nothing else of its own.
    expect('.send('.allMatches(reporting), hasLength(1));
    expect(
      'analytics.send(GameEvents.opened())'.allMatches(reporting),
      hasLength(1),
    );
  });

  test('main opens the session as this build was compiled', () {
    // No test runs `main`, so the lines that start reporting are read here
    // instead: an endpoint or a surface passed by hand, an `opened` sent next
    // to it or a client built around it would otherwise pass every test above.
    final source = File('lib/main.dart').readAsStringSync();

    expect(
      'final analytics = Reporting.openSession(version: appVersion);'
          .allMatches(source),
      hasLength(1),
    );
    expect('Reporting.openSession('.allMatches(source), hasLength(1));
    expect('analytics: analytics,'.allMatches(source), hasLength(1));
    for (final bypass in [
      'GameEvents.',
      'HttpAnalytics(',
      'NoAnalytics(',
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
