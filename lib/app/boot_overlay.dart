/// Takes the HTML loading screen down.
///
/// The overlay used to remove itself the moment Flutter's view appeared in the
/// DOM. That is not the moment the game appears: `main` mounts the binding,
/// then reads preferences and decodes forty-two level files, and only then
/// calls `runApp`. So the bar vanished and the player watched an empty
/// background for the rest of it -- which is precisely the "is this broken?"
/// this screen exists to answer.
///
/// It now comes down from here, after the first frame of the real app.
library;

export 'boot_overlay_stub.dart'
    if (dart.library.js_interop) 'boot_overlay_web.dart';
