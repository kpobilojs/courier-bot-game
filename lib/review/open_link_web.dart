import 'dart:js_interop';

/// The browser's own `window.open`, which is all a new tab needs.
///
/// No package: `url_launcher` does this through a plugin and a platform
/// channel, which is a dependency for one call the SDK can already make. An
/// extension page may open an `https://` tab without declaring a permission,
/// and the extension must keep declaring none (`extension/open_tab.js`).
@JS('window.open')
external JSObject? _windowOpen(String url, String target, String features);

/// The web build, and so the extension, can open a tab.
const linksOpenOutside = true;

/// Opens [uri] in a new tab.
///
/// `noopener` so the store page gets no handle on the game's window, and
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
