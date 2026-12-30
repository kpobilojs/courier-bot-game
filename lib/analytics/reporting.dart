import 'package:flutter/foundation.dart';

import 'analytics.dart';
import 'http_analytics.dart';

/// Whether this session reports, and as which surface. Decided once, in
/// `main`, by [openSession], before the first event is sent.
abstract final class Reporting {
  /// Where reports go. Empty — the default — means nowhere: turning collection
  /// on is an explicit act at build time (see [NoAnalytics]).
  static const endpoint = String.fromEnvironment('COURIER_ANALYTICS_ENDPOINT');

  /// The [ReportSurface] this build reports as, by name.
  ///
  /// When nothing is passed it is the platform the build was compiled for:
  /// `web` for a web build, `android` for any other. That default is what a
  /// local build and `flutter run` get, and the only build this project makes
  /// that is not for the web is the Android app, so an Android build that is
  /// given an endpoint and not the surface still reports as `android` rather
  /// than being counted as the website. The builds that report pass it anyway:
  /// the web deploy passes `web`, `tool/build_itch.sh` passes `itch` and
  /// refuses a value from its caller, and an Android release build would pass
  /// `android` beside the endpoint. The itch.io build is a web build, which is
  /// why its packer cannot leave it to this default.
  static const surface = String.fromEnvironment(
    'COURIER_SURFACE',
    defaultValue: kIsWeb ? 'web' : 'android',
  );

  /// Starts this session's reporting: decides whether it reports at all, sends
  /// `opened` if it does, and returns what the game reports through for the
  /// rest of the session.
  ///
  /// This is the only way in, and `main` calls it once. It sends `opened`
  /// itself so that nothing can be sent before the decision is made.
  ///
  /// Nothing at all is sent — `opened` included — and the session's reports go
  /// to [NoAnalytics], when any one of these holds:
  ///
  /// - **no [endpoint]** was compiled in, which is the default;
  /// - **[surface] names no [ReportSurface]**. The receiver would refuse every
  ///   report from such a build, so sending them would cost the player
  ///   requests that store nothing, and guessing a surface instead would put
  ///   one build's numbers in another's curve. The build scripts are where a
  ///   bad value is stopped; this is what happens to a build made some other
  ///   way.
  static Analytics openSession({
    required String version,
    String endpoint = Reporting.endpoint,
    String surface = Reporting.surface,
    Client? client,
  }) {
    final analytics = _decide(
      version: version,
      endpoint: endpoint,
      surface: surface,
      client: client,
    );
    analytics.send(GameEvents.opened());
    return analytics;
  }

  static Analytics _decide({
    required String version,
    required String endpoint,
    required String surface,
    required Client? client,
  }) {
    if (endpoint.isEmpty) {
      return const NoAnalytics();
    }
    final named = surfaceNamed(surface);
    if (named == null) {
      if (kDebugMode) {
        debugPrint(
          'analytics: COURIER_SURFACE "$surface" is not one of '
          '${ReportSurface.values.map((s) => s.name).join(', ')}; '
          'this build reports nothing',
        );
      }
      return const NoAnalytics();
    }
    return HttpAnalytics(
      endpoint: endpoint,
      version: version,
      surface: named,
      client: client,
    );
  }

  /// The surface called exactly [name], or null. No trimming and no case
  /// folding: the receiver accepts the three names exactly, and so does this.
  static ReportSurface? surfaceNamed(String name) {
    for (final surface in ReportSurface.values) {
      if (surface.name == name) {
        return surface;
      }
    }
    return null;
  }
}
