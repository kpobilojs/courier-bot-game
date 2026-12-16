import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'analytics.dart';

/// Posts events to one endpoint, and never lets that matter.
///
/// Fire and forget in the strongest sense: nothing awaits the send, no failure
/// is surfaced, no event is retried and none is queued. A player whose network
/// is down, or who runs a blocker, plays exactly the same game. Analytics that
/// can degrade the thing being measured is worse than no analytics.
///
/// The endpoint must send permissive CORS headers. That is not a detail: it is
/// what lets the extension declare **no permissions at all**, since a
/// cross-origin request the server allows needs no host permission — and under
/// D-022 a permission added later disables the extension for every user until
/// they approve it.
class HttpAnalytics implements Analytics {
  HttpAnalytics({
    required this.endpoint,
    required this.version,
    required this.surface,
    Client? client,
  }) : _client = client ?? const _FetchClient();

  /// Empty means no collection at all; use [NoAnalytics] instead.
  final String endpoint;

  /// Build version, so a change in the numbers can be attributed to a release.
  final String version;

  /// Which kind of build this is, so the website's numbers and the
  /// extension's stay apart. Sent by name; it is not part of [version], which
  /// stays the one number D-022 keeps in step across the pubspec, the
  /// manifest and `appVersion`.
  final ReportSurface surface;

  final Client _client;

  @override
  void send(AnalyticsEvent event) {
    if (endpoint.isEmpty) {
      return;
    }
    final body = jsonEncode({
      ...event.toJson(),
      'version': version,
      'surface': surface.name,
    });
    unawaited(
      Future<void>(() => _client.post(endpoint, body)).catchError((
        Object error,
      ) {
        // Deliberately silent in release. A failed measurement is not a
        // problem the player should ever see or feel.
        if (kDebugMode) {
          debugPrint('analytics: $error');
        }
      }),
    );
  }
}

/// The one network call this app makes, behind an interface so tests can
/// assert what would have been sent without sending it.
abstract interface class Client {
  Future<void> post(String url, String body);
}

class _FetchClient implements Client {
  const _FetchClient();

  @override
  Future<void> post(String url, String body) async {
    await http
        .post(
          Uri.parse(url),
          headers: const {'content-type': 'application/json'},
          body: body,
        )
        // A request that hangs must not hold a connection open behind a player
        // who has already moved on.
        .timeout(const Duration(seconds: 5));
  }
}
