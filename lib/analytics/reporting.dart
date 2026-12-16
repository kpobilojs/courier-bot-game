import 'package:flutter/foundation.dart';

import '../persistence/access_clock.dart';
import 'analytics.dart';
import 'consent.dart';
import 'http_analytics.dart';

/// What `main` hands the app for the session: what the game reports through,
/// and, in a build that asks first, the player's answer.
class ReportingSession {
  const ReportingSession._(this.analytics, this.consent);

  /// Every report the session makes goes through this, and nothing reaches
  /// the network except through it.
  final Analytics analytics;

  /// The answer the consent card and the About row show and change. Null in a
  /// build that does not ask (`Reporting.asksFirst`), which shows neither.
  final AnalyticsConsent? consent;
}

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
  /// the web deploy passes `web`, `tool/build_extension.sh` passes `extension`
  /// and refuses a value from its caller, and an Android release build would
  /// pass `android` beside the endpoint. The extension is a web build, which is why
  /// its packer cannot leave it to this default.
  static const surface = String.fromEnvironment(
    'COURIER_SURFACE',
    defaultValue: kIsWeb ? 'web' : 'android',
  );

  /// Whether a build of [surface] asks the player before it sends anything.
  ///
  /// The Chrome extension asks (D-071, the owner's decision of 2026-09-17):
  /// the store wants the disclosure inside the product, and agreement by a
  /// specific action, before any data is collected, and says a store
  /// description does not count. The website does not ask, and reports as it
  /// did before. Android does not ask yet. The Android build that has to
  /// changes its arm here and nothing else, because every surface's reports
  /// already go through the gate [openSession] builds, and a surface added to
  /// [ReportSurface] does not compile until it has an arm.
  static bool asksFirst(ReportSurface surface) => switch (surface) {
    ReportSurface.extension => true,
    ReportSurface.web || ReportSurface.android || ReportSurface.itch => false,
  };

  /// Whether the calendar decides what [surface] offers, or the whole
  /// catalogue is open from the first minute.
  ///
  /// The accrual (D-023) is a retention rule, and it belongs to the surfaces a
  /// player comes back to: a bookmarked site, an installed extension. itch.io
  /// is a shopfront opened once from a link, and a page that says "come back
  /// tomorrow" after twenty-five levels is the one thing that audience does
  /// not forgive — so there the whole catalogue is open (D-078).
  ///
  /// **This is not the testing switch, and the difference is the point.**
  /// `COURIER_OPEN_ALL` and `?open=all` also open everything, and a session
  /// that used either reports nothing at all, because it is somebody reviewing
  /// the game rather than playing it ([Access.calendarSkipped]). A surface
  /// whose own rule is "everything open" is the opposite case: those are
  /// players, and their reports are the only reason that surface exists. So
  /// this leaves [Access.calendarSkipped] false and reporting on, and
  /// `tool/build_itch.sh` refuses both unlock flags so that one build can
  /// never mean both things.
  ///
  /// What that breaks, for whoever reads this next: `unlocked == total` no
  /// longer implies a session that sends nothing. Ask [Access.calendarSkipped],
  /// which is what `openSession` does.
  static bool calendarApplies(ReportSurface surface) => switch (surface) {
    ReportSurface.web ||
    ReportSurface.extension ||
    ReportSurface.android => true,
    ReportSurface.itch => false,
  };

  /// Starts this session's reporting from [access]: decides whether it
  /// reports at all; in a build that [asksFirst], reads the player's answer
  /// from [consent]; sends `opened` if and when the session may; and returns
  /// both for the rest of the session.
  ///
  /// This is the only way in, and `main` calls it with the [Access] that
  /// `AccessClock.resolve` returned. It takes the [Access] itself rather than
  /// a flag so that a caller cannot hand it a literal, it takes the store
  /// rather than an answer so that a caller cannot hand it an Allow, and it
  /// sends `opened` itself so that nothing can be sent before both are
  /// decided.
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
  ///   way;
  /// - **[Access.calendarSkipped]**: a testing switch, not the calendar,
  ///   decided which levels are open this session — `?open=all` on the test
  ///   site, or `COURIER_OPEN_ALL` in a local build (`AccessClock`). That
  ///   session is somebody reviewing the game rather than playing it, and its
  ///   reports would be counted as a player's: an open with every level open,
  ///   starts on levels no new player can reach yet. The unlock is remembered,
  ///   so this lasts until `?open=days` gives the calendar back — and
  ///   reporting with it, from the page that parameter is opened on.
  ///
  /// **In a build that [asksFirst]**, what is left goes out only while the
  /// player's answer is Allow. Until they answer, and after No thanks, the
  /// gate drops every report. None is queued, so nothing that happened before
  /// an Allow is sent after it. `opened` describes the session rather than
  /// something the player did, and it goes once, at the moment the answer
  /// becomes Allow: on the card, on the About screen, or at launch when an
  /// earlier session kept Allow. Turned off and on again, the session does not
  /// send it twice.
  ///
  /// A build that asks shows the card whether or not it was given an endpoint,
  /// and whether or not the calendar was skipped: the question is the same,
  /// and what follows an Allow is nothing at all. That over-declares, which is
  /// the safe direction (D-068).
  static Future<ReportingSession> openSession({
    required Access access,
    required ConsentStore consent,
    required String edition,
    required String version,
    String endpoint = Reporting.endpoint,
    String surface = Reporting.surface,
    Client? client,
  }) async {
    final reports = _decide(
      access: access,
      version: version,
      endpoint: endpoint,
      surface: surface,
      client: client,
    );
    final named = surfaceNamed(surface);
    // A build that does not ask reads nothing from the device for this.
    final answer = named != null && asksFirst(named)
        ? AnalyticsConsent(choice: await consent.read(), store: consent)
        : null;
    return ReportingSession._(
      _ConsentGate(
        reports,
        answer,
        GameEvents.opened(edition: edition, open: access.unlocked),
      ),
      answer,
    );
  }

  static Analytics _decide({
    required Access access,
    required String version,
    required String endpoint,
    required String surface,
    required Client? client,
  }) {
    if (endpoint.isEmpty || access.calendarSkipped) {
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

/// The one place a session's reports pass on their way out.
///
/// With no consent — a build that does not ask — it passes everything, and
/// `opened` goes as soon as the gate is built, before the first frame, as it
/// did before there was a gate. With one, it passes nothing unless the answer
/// is Allow.
class _ConsentGate implements Analytics {
  _ConsentGate(this._reports, this._consent, this._opened) {
    _consent?.addListener(_release);
    _release();
  }

  final Analytics _reports;
  final AnalyticsConsent? _consent;

  /// Until it has been sent. Built once, so the count of open levels it
  /// carries is the one this session opened with.
  AnalyticsEvent? _opened;

  bool get _open => _consent?.allowed ?? true;

  /// Sends `opened`, once, as soon as the session may report.
  void _release() {
    final opened = _opened;
    if (opened != null && _open) {
      _opened = null;
      _reports.send(opened);
    }
  }

  @override
  void send(AnalyticsEvent event) {
    if (_open) {
      _reports.send(event);
    }
  }
}
