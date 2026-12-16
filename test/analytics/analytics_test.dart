import 'dart:convert';

import 'package:courier_bot/analytics/analytics.dart';
import 'package:courier_bot/analytics/http_analytics.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingClient implements Client {
  final sent = <String>[];
  Object? failWith;

  @override
  Future<void> post(String url, String body) async {
    sent.add(body);
    if (failWith != null) {
      throw failWith!;
    }
  }
}

void main() {
  test('no endpoint means nothing is sent', () async {
    final client = _RecordingClient();
    HttpAnalytics(
      endpoint: '',
      version: '0.1.0',
      surface: ReportSurface.web,
      client: client,
    ).send(GameEvents.levelStarted('starter-001'));

    await Future<void>.delayed(Duration.zero);
    expect(client.sent, isEmpty);
  });

  test('an event carries what it says and nothing more', () async {
    final client = _RecordingClient();
    HttpAnalytics(
      endpoint: 'https://example.invalid/e',
      version: '0.1.0',
      surface: ReportSurface.web,
      client: client,
    ).send(GameEvents.levelCompleted('starter-005', commands: 9, par: 8));

    await Future<void>.delayed(Duration.zero);
    expect(client.sent, hasLength(1));

    final payload = jsonDecode(client.sent.single) as Map<String, Object?>;
    expect(payload, {
      'event': 'level_completed',
      'level': 'starter-005',
      'commands': 9,
      'par': 8,
      'version': '0.1.0',
      'surface': 'web',
    });
  });

  test('every report names the surface the build was made for', () async {
    for (final surface in ReportSurface.values) {
      final client = _RecordingClient();
      final analytics = HttpAnalytics(
        endpoint: 'https://example.invalid/e',
        version: '0.1.0',
        surface: surface,
        client: client,
      );
      for (final event in [
        GameEvents.opened(edition: 'full', open: 25),
        GameEvents.levelStarted('starter-001'),
        GameEvents.levelCompleted('starter-001', commands: 5, par: 5),
        GameEvents.runFailed('starter-001', 'blocked'),
      ]) {
        analytics.send(event);
      }
      await Future<void>.delayed(Duration.zero);

      expect(client.sent, hasLength(4));
      for (final body in client.sent) {
        final payload = jsonDecode(body) as Map<String, Object?>;
        expect(payload['surface'], surface.name);
        // The surface is its own key, not folded into the version: D-022
        // keeps that one number the same across the pubspec, the manifest
        // and `appVersion`, and every surface of a release shares it.
        expect(payload['version'], '0.1.0');
      }
    }
  });

  test('the surfaces are the four the receiver accepts', () {
    // `server/test_events.py` reads this enum and holds the receiver's rule
    // to it; this is the Dart half, so a rename fails here too. A name added
    // here reaches a deployed receiver only when `server/` is merged and
    // redeployed, and a name it does not know is refused silently, with a 204
    // and no row -- so the order is the receiver first, the build second.
    expect(ReportSurface.values.map((s) => s.name), [
      'web',
      'extension',
      'android',
      'itch',
    ]);
  });

  test('no event carries an identifier of any kind', () async {
    final client = _RecordingClient();
    final analytics = HttpAnalytics(
      endpoint: 'https://example.invalid/e',
      version: '0.1.0',
      surface: ReportSurface.web,
      client: client,
    );

    for (final event in [
      GameEvents.opened(edition: 'demo', open: 25),
      GameEvents.levelStarted('starter-001'),
      GameEvents.levelCompleted('starter-001', commands: 5, par: 5),
      GameEvents.runFailed('starter-001', 'blocked'),
    ]) {
      analytics.send(event);
    }
    await Future<void>.delayed(Duration.zero);

    // The whole privacy claim rests on this: every event has to stand alone,
    // with nothing that could join it to another event or to a person.
    const forbidden = [
      'id',
      'user',
      'session',
      'device',
      'client',
      'uuid',
      'install',
      'time',
      'ip',
    ];
    for (final body in client.sent) {
      final payload = jsonDecode(body) as Map<String, Object?>;
      for (final key in payload.keys) {
        for (final word in forbidden) {
          expect(
            key.toLowerCase(),
            isNot(contains(word)),
            reason:
                'The key "$key" looks like an identifier, and no event '
                'may carry one.',
          );
        }
      }
    }
  });

  test('a failed send never surfaces and never blocks', () async {
    final client = _RecordingClient()..failWith = StateError('offline');

    // The absence of a thrown error here is the assertion: a player whose
    // network is down plays exactly the same game.
    HttpAnalytics(
      endpoint: 'https://example.invalid/e',
      version: '0.1.0',
      surface: ReportSurface.web,
      client: client,
    ).send(GameEvents.levelStarted('starter-001'));

    await Future<void>.delayed(Duration.zero);
    expect(client.sent, hasLength(1));
  });

  test('the disabled implementation is a no-op', () {
    const NoAnalytics().send(GameEvents.levelStarted('starter-001'));
  });
}
