/// What the game reports, and what it deliberately does not.
///
/// The whole design is a consequence of two constraints, and both are worth
/// keeping in view when this file is edited.
///
/// **Manifest V3 forbids remote code**, so there is no analytics SDK here and
/// there cannot be one: the usual vendor snippet loads a script from their
/// host, which a Chrome extension may not do. Events are plain JSON posted to
/// one endpoint.
///
/// **No identifiers, of any kind.** No user ID, no device ID, no cookie, no
/// stored key, not even a session ID held in memory. Every event stands alone:
/// nothing here can be joined into a person's history, and the privacy page
/// says as much.
///
/// What that costs is real and should be stated rather than discovered: there
/// is no retention figure, no per-player funnel, and no unique-player count.
/// What it buys is the only question the fun gate actually needs answered —
/// **which level do people stop on**.
library;

/// One thing worth knowing, with no way back to who did it.
class AnalyticsEvent {
  const AnalyticsEvent(this.name, [this.properties = const {}]);

  final String name;
  final Map<String, Object?> properties;

  Map<String, Object?> toJson() => {'event': name, ...properties};
}

abstract interface class Analytics {
  void send(AnalyticsEvent event);
}

/// Which kind of build sent a report.
///
/// The website and the Chrome extension are different audiences reached in
/// different ways — a post sends people to one, the store to the other — and a
/// drop-off curve that adds them together cannot say which of them stopped.
/// So every report names its surface, and the receiver keeps them apart.
///
/// It is decided when the build is made, not detected while it runs:
/// `.github/workflows/deploy-web.yml` passes `COURIER_SURFACE=web`,
/// `tool/build_extension.sh` passes `COURIER_SURFACE=extension` and refuses the
/// flag from its caller, and a build given none is `web` if it was compiled
/// for the web and `android` if not (see `lib/analytics/reporting.dart`).
/// `server/test_events.py` holds these names, and every value a build passes,
/// to the values the receiver accepts.
enum ReportSurface {
  /// The website: the deploy workflow's build, and a web build not told
  /// otherwise.
  web,

  /// The Chrome extension, as `tool/build_extension.sh` packs it. It is a web
  /// build, so it has to be told. It is the one surface that asks the player
  /// before it sends anything (`Reporting.asksFirst`, D-071).
  extension,

  /// The Android app. No Android build reports yet, and the receiver already
  /// accepts the name, so that build needs no server change. A build that is
  /// not for the web reports as this unless told otherwise, and a release
  /// build should pass it all the same.
  android,

  /// itch.io, as `tool/build_itch.sh` packs it (D-078). A web build, so it
  /// has to be told. How many people arrived there is answered by itch.io's
  /// own page statistics, which count their page on their server and need
  /// nothing from us.
  itch,
}

/// Does nothing, and is what ships whenever no endpoint is configured.
///
/// That is the default deliberately: a build with no endpoint collects
/// nothing, needs no disclosure and needs no privacy policy, so turning
/// collection on is an explicit act at build time rather than something that
/// happens by forgetting.
class NoAnalytics implements Analytics {
  const NoAnalytics();

  @override
  void send(AnalyticsEvent event) {}
}

/// The events the game reports. Kept in one place so the list can be read in
/// full, which is also what the store's data disclosure has to describe.
abstract final class GameEvents {
  /// The game was opened, and nothing else: every level is open from the
  /// first launch (D-080), so there is no count of them worth sending. In a
  /// build that asks first it goes when the player allows the counts, not at
  /// launch (`Reporting.openSession`).
  static AnalyticsEvent opened() => const AnalyticsEvent('opened');

  /// A level was started. This is the denominator of the drop-off curve.
  static AnalyticsEvent levelStarted(String levelId) =>
      AnalyticsEvent('level_started', {'level': levelId});

  /// A level was finished, and in how many commands against its par. The
  /// spread of this against par is the difficulty signal.
  static AnalyticsEvent levelCompleted(
    String levelId, {
    required int commands,
    required int par,
  }) => AnalyticsEvent('level_completed', {
    'level': levelId,
    'commands': commands,
    'par': par,
  });

  /// A run ended without a delivery, and why. Names the outcome, never the
  /// program: `docs/ANALYTICS.md` forbids logging what the player typed, and a
  /// command sequence is what the player typed.
  static AnalyticsEvent runFailed(String levelId, String outcome) =>
      AnalyticsEvent('run_failed', {'level': levelId, 'outcome': outcome});
}
