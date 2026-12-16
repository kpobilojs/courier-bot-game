import 'dart:js_interop';

/// Defined inline in `web/index.html`, before the engine is fetched, so it
/// exists by the time any Dart runs.
@JS('courierBooted')
external JSFunction? get _courierBooted;

void hideBootOverlay() {
  try {
    _courierBooted?.callAsFunction();
  } catch (_) {
    // A loading screen that will not come down is a bug; a loading screen that
    // takes the game with it is a worse one. The page's own timers still put a
    // "try again" in front of the player if this never runs.
  }
}
