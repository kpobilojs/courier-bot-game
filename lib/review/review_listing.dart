/// The one rule for which review URLs the game will link to (D-052).
///
/// A file of its own that imports nothing, so the game is not the only thing
/// that runs it. `tool/build_extension.sh` asks this same function, through
/// `tool/check_review_url.dart`, before it builds. The packer used to keep its
/// own copy of the rule in shell, and the copy was looser: it passed an
/// `https://` address with no host, which the game then turned off without a
/// word. One function cannot disagree with itself.
library;

/// The listing [raw] names, or null if it cannot be one.
///
/// Strict on purpose. The address is compiled in and an installed extension
/// keeps it, so a typo turns the invitation off rather than sending players
/// somewhere wrong. That covers a stray space, `http://`, a bare ID and a
/// missing host.
///
/// Whitespace is refused before parsing because [Uri.tryParse] does not refuse
/// it. It percent-encodes it instead: a trailing space pasted with the address
/// became `%20` on the end of the item's ID, which is a store page that does
/// not exist.
Uri? reviewListingFrom(String raw) {
  if (raw.contains(RegExp(r'\s'))) {
    return null;
  }
  final uri = Uri.tryParse(raw);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
    return null;
  }
  return uri;
}
