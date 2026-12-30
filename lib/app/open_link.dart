/// Takes the player out of the game to a page, where the platform can.
///
/// The About screen opens the privacy page and the contact address through
/// this, split the way `lib/app/boot_overlay.dart` is: the web build opens a
/// tab, and every other platform answers that it cannot, which leaves those
/// rows as text to read rather than buttons that do nothing.
library;

export 'open_link_stub.dart' if (dart.library.js_interop) 'open_link_web.dart';

/// The `https` address [raw] names, or null if it cannot be one.
///
/// Strict on purpose. The address is compiled into the build, so a typo leaves
/// the link out rather than sending players somewhere wrong. That covers a
/// stray space, `http://`, a bare name and a missing host.
///
/// Whitespace is refused before parsing because [Uri.tryParse] does not refuse
/// it. It percent-encodes it instead: a trailing space pasted with the address
/// becomes `%20` on the end of the path, which is a page that does not exist.
Uri? httpsAddress(String raw) {
  if (raw.contains(RegExp(r'\s'))) {
    return null;
  }
  final uri = Uri.tryParse(raw);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
    return null;
  }
  return uri;
}
