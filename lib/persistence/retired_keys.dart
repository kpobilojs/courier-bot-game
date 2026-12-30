import 'package:shared_preferences/shared_preferences.dart';

/// Keys an earlier build wrote and nothing reads any more.
///
/// Until every level was open from the first launch (D-080), the game kept the
/// day it was first opened, which the levels accrued from, and on the website
/// whether `?open=all` had unlocked them for testing. Until the Chrome
/// extension was retired (D-081), it kept the player's answer about the
/// anonymous counts and which review invitations had been shown. All of them
/// are removed at launch, so a device keeps only what `web/legal/privacy.html`
/// says it keeps.
abstract final class RetiredKeys {
  static const names = {
    'courier_bot_first_seen_v1',
    'courier_bot_url_unlock_v1',
    'courier_bot_counts_consent_v1',
    'courier_bot_review_invitation_v1',
  };

  /// Removes every key in [names]. Storage that cannot be reached is left as
  /// it is: the keys are unread either way, and a failure here must not stop
  /// the launch.
  static Future<void> remove(SharedPreferencesAsync preferences) async {
    try {
      await preferences.clear(allowList: names);
    } catch (_) {}
  }
}
