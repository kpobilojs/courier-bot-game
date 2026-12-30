import 'dart:js_interop';

/// The browser's own `window.open`, which is all a new tab needs.
///
/// No package: `url_launcher` does this through a plugin and a platform
/// channel, which is a dependency for one call the SDK can already make.
@JS('window.open')
external JSObject? _windowOpen(String url, String target, String features);

/// The web build can open a tab.
const linksOpenOutside = true;

/// Opens [uri] in a new tab.
///
/// `noopener` so the page gets no handle on the game's window, and
/// `noreferrer` so it is not told which page sent the player. With `noopener`
/// the browser returns null whether or not a tab opened, so the only failure
/// this can see is a throw.
Future<bool> openOutside(Uri uri) async {
  try {
    _windowOpen(uri.toString(), '_blank', 'noopener,noreferrer');
    return true;
  } catch (_) {
    return false;
  }
}
