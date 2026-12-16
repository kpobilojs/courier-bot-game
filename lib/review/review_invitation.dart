import 'package:shared_preferences/shared_preferences.dart';

import 'open_link.dart';
import 'review_listing.dart';

/// Takes the player to [uri], outside the game. True when the platform took it.
typedef LinkOpener = Future<bool> Function(Uri uri);

/// The invitation to rate the game on its store listing (D-052).
///
/// **Twice in the life of an install, and the cap is the feature.** Once after
/// the player finishes the level at catalogue position 29, once after the one
/// at position 50 -- positions, not ids, because `starter-014` is level 29
/// (D-055). Each is shown at most once. A replay is not a new occasion: once
/// an invitation has been shown, finishing its level again does nothing.
///
/// Deliberately not part of `ProgressState`, for the reason `AccessClock` is
/// not: that schema rejects any version but its own and the repository turns a
/// failed load into empty progress, so widening it is the one change that could
/// quietly erase somebody's game (D-022). What has been shown lives under a key
/// of its own.
///
/// Reports nothing. Whether an invitation was shown, taken or dismissed is not
/// an analytics event (owner, 2026-09-17): what the game collects is the list
/// the privacy page states, and this adds nothing to it.
class ReviewInvitation {
  ReviewInvitation._(this._preferences, this.listing, this._open, this._shown);

  /// The catalogue positions, counted from one, where finishing the level
  /// earns an invitation -- once each. Two, and not a tuning constant: a third
  /// is a product decision for the owner (D-052).
  static const anchors = <int>{29, 50};

  /// The listing's public address, given at build time.
  ///
  /// Not a constant in the code because it does not exist yet: the Chrome Web
  /// Store assigns the item's ID at first upload, and the listing URL carries
  /// it. Empty -- which is every build until someone passes it -- turns the
  /// feature off entirely, and so does anything [reviewListingFrom] refuses.
  /// The live web build and today's extension pass nothing.
  ///
  ///     --dart-define=COURIER_REVIEW_URL=https://chromewebstore.google.com/detail/courier-bot/<item-id>
  static const listingUrl = String.fromEnvironment('COURIER_REVIEW_URL');

  static const _key = 'courier_bot_review_invitation_v1';

  /// The invitation this build and this install can offer, or null for none.
  ///
  /// Null when there is no valid [url], when the platform has no way to open
  /// one and no [open] was given, and when what has been shown cannot be read:
  /// an invitation that cannot remember being shown cannot keep to the cap.
  /// With no listing, storage is not touched at all.
  static Future<ReviewInvitation?> load(
    SharedPreferencesAsync preferences, {
    String url = listingUrl,
    LinkOpener? open,
  }) async {
    final listing = reviewListingFrom(url);
    if (listing == null) {
      return null;
    }
    final opener = open ?? (linksOpenOutside ? openOutside : null);
    if (opener == null) {
      return null;
    }
    try {
      final stored = await preferences.getStringList(_key) ?? const [];
      return ReviewInvitation._(preferences, listing, opener, {
        for (final entry in stored) ?int.tryParse(entry),
      });
    } catch (_) {
      return null;
    }
  }

  final SharedPreferencesAsync _preferences;
  final LinkOpener _open;
  final Set<int> _shown;

  /// Where "Rate it" goes.
  final Uri listing;

  /// The anchors already shown on this install.
  Set<int> get shown => Set.unmodifiable(_shown);

  /// Whether finishing the level at [levelNumber] would earn an invitation.
  bool isDueAfter(int levelNumber) =>
      anchors.contains(levelNumber) && !_shown.contains(levelNumber);

  /// Call once the level at catalogue position [levelNumber] has been
  /// delivered. True means show the invitation now, and it has already been
  /// written down as shown -- so leaving the screen, dismissing it or closing
  /// the tab all spend it the same way.
  ///
  /// Written before it is shown, not after. If the write fails the answer is
  /// false: an invitation this install cannot remember is one it would show
  /// again on the next replay, and the cap is the feature.
  Future<bool> claimAfterFinishing(int levelNumber) async {
    if (!isDueAfter(levelNumber)) {
      return false;
    }
    // Taken before the await, so a second delivery while the write is in
    // flight cannot claim the same anchor again.
    _shown.add(levelNumber);
    try {
      final sorted = _shown.toList()..sort();
      await _preferences.setStringList(_key, [
        for (final anchor in sorted) '$anchor',
      ]);
    } catch (_) {
      return false;
    }
    return true;
  }

  /// Opens the listing. Never throws: a link that did not open must not take
  /// the solved level with it.
  Future<bool> openListing() async {
    try {
      return await _open(listing);
    } catch (_) {
      return false;
    }
  }
}
