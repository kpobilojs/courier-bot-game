// Answers whether the game would link to a review URL, by asking the game.
//
//   dart run tool/check_review_url.dart <url>
//
// Exits 0 when the game would invite a review at <url>, and 1 when it would
// switch the invitation off. `tool/build_extension.sh` runs this before it
// builds, so the packer's rule is the game's rule rather than a copy of it
// (D-052).
import 'dart:io';

import 'package:courier_bot/review/review_listing.dart';

void main(List<String> arguments) {
  if (arguments.length != 1) {
    stderr.writeln('usage: dart run tool/check_review_url.dart <url>');
    exit(2);
  }
  exit(reviewListingFrom(arguments.single) == null ? 1 : 0);
}
