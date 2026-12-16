import 'package:shared_preferences/shared_preferences.dart';

/// What is open this session, and what decided it.
class Access {
  const Access({required this.unlocked, required this.calendarSkipped});

  /// How many levels are open, counted from the start of the catalogue.
  final int unlocked;

  /// Whether a testing switch — [AccessClock.openEverything], or `?open=all`
  /// in a build with [AccessClock.urlUnlock] — decided [unlocked] instead of
  /// the calendar.
  ///
  /// A session like that is somebody reviewing the game, and it sends no
  /// reports at all (`Reporting.openSession`): every level open is not
  /// something a player's first visit can look like, and its starts would be
  /// counted on levels no player can reach yet.
  final bool calendarSkipped;
}

/// Remembers the day the player first opened the game, which is what levels
/// accrue from (D-023).
///
/// Deliberately not part of [ProgressState]: that schema rejects any version
/// but its own and the repository turns a failed load into empty progress, so
/// widening it is the one change that could quietly erase somebody's game
/// (D-022). A separate key cannot do that.
class AccessClock {
  const AccessClock(this._preferences);

  static const _key = 'courier_bot_first_seen_v1';

  /// Levels open on the first day. Enough to show the game rather than tease
  /// it: the free tier's job here is reach, not conversion.
  static const openAtFirstVisit = 25;

  /// Opens the whole catalogue regardless of the calendar.
  ///
  /// For playing the game while building it — a build that waits a fortnight
  /// to show its own last level cannot be reviewed. Never set on a release:
  /// it is a build-time flag, so a shipped build has it off unless somebody
  /// typed it, and `tool/build_extension.sh` refuses it.
  static const openEverything = bool.fromEnvironment('COURIER_OPEN_ALL');

  /// Whether this build will honour `?open=all` in the page URL.
  ///
  /// The test site needs a way in to the levels the calendar has not reached:
  /// there is no point asking somebody to review level 40 in a fortnight. This
  /// is that way in, and it is deliberately a *build-time* switch guarding a
  /// runtime one — the deploy workflow sets it, `tool/build_extension.sh`
  /// refuses it, so the published extension cannot be talked into it by a URL.
  ///
  /// It is not a secret and is not meant to be. The whole catalogue is already
  /// in the bundle any visitor downloads (D-023: everything ships free and the
  /// calendar decides what is *offered*), so this hands out nothing that was
  /// being withheld — it only lets the person testing skip the wait.
  static const urlUnlock = bool.fromEnvironment('COURIER_URL_UNLOCK');

  static const _unlockedKey = 'courier_bot_url_unlock_v1';

  final SharedPreferencesAsync _preferences;

  /// How many levels are open, given a catalogue of [total] levels.
  ///
  /// One more per calendar day since the first visit, whether or not the
  /// player came back — someone returning after a week finds seven waiting,
  /// which is a reason to return; one is not. The ceiling is the catalogue
  /// itself, so it rises with each release instead of being a number here.
  Future<int> unlockedCount({
    required int total,
    DateTime? now,
    String? request,
    bool calendarApplies = true,
  }) async => (await resolve(
    total: total,
    now: now,
    request: request,
    calendarApplies: calendarApplies,
  )).unlocked;

  /// [unlockedCount], and whether a testing switch rather than the calendar
  /// decided it. `main` needs both: the count for the level list, and the
  /// switch because a session that skipped the calendar reports nothing.
  /// [calendarApplies] false opens the whole catalogue as *this surface's
  /// rule* rather than as a testing switch, which is why it returns
  /// [Access.calendarSkipped] false and leaves reporting on
  /// (`Reporting.calendarApplies`, D-078). `main` passes what the build's
  /// surface says; nothing else does.
  ///
  /// The testing switches are read first deliberately. A build that somehow
  /// carried both would report nothing, which is the safe direction: a
  /// reviewer's session counted as a player's cannot be taken back out of the
  /// data afterwards.
  Future<Access> resolve({
    required int total,
    DateTime? now,
    String? request,
    bool calendarApplies = true,
  }) async {
    if (openEverything) {
      return Access(unlocked: total, calendarSkipped: true);
    }
    if (urlUnlock && await _resolveUrlUnlock(request)) {
      return Access(unlocked: total, calendarSkipped: true);
    }
    if (!calendarApplies) {
      return Access(unlocked: total, calendarSkipped: false);
    }
    final today = now ?? DateTime.now();
    final first = await _firstSeen(today);
    final days = _wholeDaysBetween(first, today);
    final open = openAtFirstVisit + days;
    return Access(
      unlocked: open > total ? total : open,
      calendarSkipped: false,
    );
  }

  /// Reads `?open=all` / `?open=days` out of [request] and remembers the answer.
  ///
  /// Remembered, because a query string survives exactly one navigation and
  /// nobody wants to retype it on every reload; and reversible, because a
  /// tester who has seen the whole catalogue still needs to check what a new
  /// player meets. `?open=days` puts the calendar back.
  Future<bool> _resolveUrlUnlock(String? request) async {
    final asked = request == null ? null : Uri.tryParse(request);
    final open = asked?.queryParameters['open'];

    try {
      if (open == 'all') {
        await _preferences.setBool(_unlockedKey, true);
        return true;
      }
      if (open != null) {
        await _preferences.setBool(_unlockedKey, false);
        return false;
      }
      return await _preferences.getBool(_unlockedKey) ?? false;
    } catch (_) {
      // Storage can be unavailable, and an unreadable flag is not an unlocked
      // one. The query parameter still works for this page load.
      return open == 'all';
    }
  }

  Future<DateTime> _firstSeen(DateTime today) async {
    try {
      final stored = await _preferences.getString(_key);
      final parsed = stored == null ? null : DateTime.tryParse(stored);
      if (parsed != null) {
        return parsed;
      }
      await _preferences.setString(_key, today.toIso8601String());
    } catch (_) {
      // Storage can be unavailable — a private window, a cleared profile. The
      // player then sees the opening set again, which is a far better failure
      // than an empty list.
    }
    return today;
  }

  /// Calendar days, not elapsed hours: someone who first plays at 23:50 should
  /// find a new level ten minutes later, not a day later.
  static int _wholeDaysBetween(DateTime from, DateTime to) {
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day);
    final days = end.difference(start).inDays;
    return days < 0 ? 0 : days;
  }
}
