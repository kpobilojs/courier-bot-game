import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What the player has said about the anonymous counts.
enum ConsentChoice {
  /// Not asked yet, or the answer could not be read back. Nothing is sent.
  unasked,

  /// Allow: the session reports, `opened` first.
  allowed,

  /// No thanks: nothing is ever sent, until the player turns it on.
  declined,
}

/// The player's answer, kept on the device under a key of its own.
///
/// Deliberately not part of `ProgressState`, for the reason `AccessClock` is
/// not: that schema rejects any version but its own and the repository turns a
/// failed load into empty progress, so widening it is the one change that
/// could quietly erase somebody's game (D-022). A separate key cannot do that.
///
/// Every failure falls towards asking again. A value that cannot be read, or
/// is not one this build wrote, is [ConsentChoice.unasked], so the card is
/// shown and nothing is sent unless the player allows it; a write that fails
/// leaves this session with the answer it was given and the next one asking.
class ConsentStore {
  const ConsentStore(this._preferences);

  /// Written only by a build that asks (`Reporting.asksFirst`), and only when
  /// the player answers. `web/legal/privacy.html` lists it with what else the
  /// game keeps on the device.
  static const key = 'courier_bot_counts_consent_v1';

  final SharedPreferencesAsync _preferences;

  Future<ConsentChoice> read() async {
    try {
      return switch (await _preferences.getString(key)) {
        'allowed' => ConsentChoice.allowed,
        'declined' => ConsentChoice.declined,
        _ => ConsentChoice.unasked,
      };
    } catch (_) {
      return ConsentChoice.unasked;
    }
  }

  /// Keeps [choice], and says whether it was kept.
  Future<bool> write(ConsentChoice choice) async {
    try {
      if (choice == ConsentChoice.unasked) {
        await _preferences.remove(key);
      } else {
        await _preferences.setString(key, choice.name);
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}

/// The player's answer in a build that asks before it reports, as the screens
/// read it and change it.
///
/// It sends nothing and decides nothing about sending. `Reporting.openSession`
/// builds the one a session uses and puts its reports behind it; this is what
/// the consent card on the level list and the row on the About screen are
/// given, to show the answer and to change it.
class AnalyticsConsent extends ChangeNotifier
    implements ValueListenable<ConsentChoice> {
  AnalyticsConsent({required ConsentChoice choice, ConsentStore? store})
    : _choice = choice,
      _store = store;

  final ConsentStore? _store;
  ConsentChoice _choice;

  /// Every write goes after the one before it, so two answers given quickly
  /// cannot be kept in the wrong order.
  Future<void> _writes = Future<void>.value();

  @override
  ConsentChoice get value => _choice;

  /// Whether the session may report.
  bool get allowed => _choice == ConsentChoice.allowed;

  /// Whether the card is still owed an answer.
  bool get unanswered => _choice == ConsentChoice.unasked;

  /// Allow. The session's reports start at once, `opened` first.
  Future<void> allow() => _answer(ConsentChoice.allowed);

  /// No thanks, or turning the counts off. Nothing more is sent from here on.
  Future<void> decline() => _answer(ConsentChoice.declined);

  /// Changes the answer in memory first, so it holds for this session whether
  /// or not the device keeps it, then keeps it. The future completes when it
  /// has been written, or has failed to be.
  Future<void> _answer(ConsentChoice choice) {
    if (choice != _choice) {
      _choice = choice;
      notifyListeners();
    }
    final store = _store;
    if (store == null) {
      return _writes;
    }
    // The answer as it stands when the write runs, not as it stood when the
    // write was queued: the last answer given is the one kept.
    return _writes = _writes.then((_) => store.write(_choice));
  }
}
