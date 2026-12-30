/// Nothing off the web can open a page outside the game yet.
const linksOpenOutside = false;

/// Always false: see [linksOpenOutside].
Future<bool> openOutside(Uri uri) async => false;
