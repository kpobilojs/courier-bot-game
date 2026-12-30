import 'package:courier_bot/app/open_link.dart';
import 'package:flutter_test/flutter_test.dart';

/// The rule for which addresses the game links to: `COURIER_CONTACT_URL` is
/// compiled into the build, so a mistake in it has to leave the link out.
void main() {
  const issues = 'https://github.com/example/courier-bot/issues';

  test('an https address with a host is taken as it is', () {
    expect(httpsAddress(issues), Uri.parse(issues));
  });

  test('anything but an https address with a host is refused', () {
    for (final raw in [
      '',
      'http://github.com/example/courier-bot/issues',
      ' $issues',
      'github.com/example/courier-bot/issues',
      'courier-bot',
      'https://',
      // A scheme and a path, but no host.
      'https:///example/courier-bot/issues',
      'https://:443/example/courier-bot/issues',
      // Uri.tryParse would keep these as %20 and %0A on the end of the path.
      '$issues ',
      '$issues\n',
      'https://github.com/example/courier bot/issues',
      'javascript:alert(1)',
    ]) {
      expect(
        httpsAddress(raw),
        isNull,
        reason: '"$raw" must not become a link players are sent to.',
      );
    }
  });

  test('off the web nothing opens, and it says so', () async {
    // Tests run on the VM, which takes the stub side of the seam.
    expect(linksOpenOutside, isFalse);
    expect(await openOutside(Uri.parse(issues)), isFalse);
  });
}
