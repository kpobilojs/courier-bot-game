/// Takes the player out of the game to a page, where the platform can.
///
/// The seam the review invitation (D-052) opens its listing through, split the
/// way `lib/app/boot_overlay.dart` is: the web build opens a tab, and every
/// other platform answers that it cannot, which turns the invitation off there
/// rather than showing a button that does nothing.
///
/// Android is the other half this leaves room for. When it arrives it will
/// want Play's in-app review flow rather than a link, and that belongs behind
/// these same two names, not in the widget that asks.
library;

export 'open_link_stub.dart' if (dart.library.js_interop) 'open_link_web.dart';
