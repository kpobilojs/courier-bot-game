import 'package:courier_bot/persistence/local_progress_repository.dart';
import 'package:courier_bot/persistence/progress_state.dart';
import 'package:courier_bot/review/review_invitation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _listing = 'https://chromewebstore.google.com/detail/courier-bot/abc';

/// The store invitation's rule and its memory (D-052), without a screen.
///
/// Every "restart" here is a fresh [ReviewInvitation.load] over the same
/// in-memory store, which is what a new page load is: nothing survives it but
/// what was written.
void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  final opened = <Uri>[];
  Future<bool> opener(Uri uri) async {
    opened.add(uri);
    return true;
  }

  setUp(opened.clear);

  Future<ReviewInvitation> load({String url = _listing}) async {
    final invitation = await ReviewInvitation.load(
      SharedPreferencesAsync(),
      url: url,
      open: opener,
    );
    return invitation!;
  }

  group('off', () {
    test(
      'an ordinary build has no listing, so there is no invitation',
      () async {
        // The define is what turns this on, and nothing in CI, the web deploy
        // or today's extension passes it.
        expect(ReviewInvitation.listingUrl, isEmpty);
        expect(
          await ReviewInvitation.load(SharedPreferencesAsync(), open: opener),
          isNull,
        );
      },
    );

    test('an empty URL is off, and off does not touch storage', () async {
      final preferences = SharedPreferencesAsync();

      expect(
        await ReviewInvitation.load(preferences, url: '', open: opener),
        isNull,
      );
      expect(await preferences.getKeys(), isEmpty);
    });

    test('anything but an https URL with a host is off', () async {
      for (final url in [
        'http://chromewebstore.google.com/detail/courier-bot/abc',
        ' $_listing',
        'chromewebstore.google.com/detail/courier-bot/abc',
        'abcdefghijklmnopabcdefghijklmnop',
        'https://',
        // A scheme and a path, but no host. The packer's old copy of the rule
        // let these through (D-052).
        'https:///detail/courier-bot/abc',
        'https://:443/detail/courier-bot/abc',
        // Uri.tryParse would keep these as %20 and %0A on the item's ID.
        '$_listing ',
        '$_listing\n',
        'https://chromewebstore.google.com/detail/courier bot/abc',
        'javascript:alert(1)',
      ]) {
        expect(
          await ReviewInvitation.load(
            SharedPreferencesAsync(),
            url: url,
            open: opener,
          ),
          isNull,
          reason: '"$url" must not become a link players are sent to.',
        );
      }
    });

    test('a platform that cannot open a link has no invitation', () async {
      // Tests run on the VM, which takes the stub side of the seam: no opener
      // given, nothing to open with, so no button that does nothing.
      expect(
        await ReviewInvitation.load(SharedPreferencesAsync(), url: _listing),
        isNull,
      );
    });

    test('unreadable memory is off: the cap cannot be kept blind', () async {
      SharedPreferencesAsyncPlatform.instance = _BrokenPreferences(
        readFails: true,
      );

      expect(
        await ReviewInvitation.load(
          SharedPreferencesAsync(),
          url: _listing,
          open: opener,
        ),
        isNull,
      );
    });
  });

  group('when', () {
    test(
      'finishing level 29 invites, and so does finishing level 50',
      () async {
        final invitation = await load();

        expect(await invitation.claimAfterFinishing(29), isTrue);
        expect(await invitation.claimAfterFinishing(50), isTrue);
      },
    );

    test('no other position invites', () async {
      final invitation = await load();

      for (var level = 1; level <= 60; level++) {
        if (level == 29 || level == 50) {
          continue;
        }
        expect(
          await invitation.claimAfterFinishing(level),
          isFalse,
          reason: 'Level $level is not an anchor.',
        );
      }
      expect(invitation.shown, isEmpty);
    });

    test('the anchors are positions 29 and 50, and only those', () {
      // Positions in the catalogue, not level ids: `starter-014` is level 29
      // (D-055). Changing this set is a product decision, not a tuning one.
      expect(ReviewInvitation.anchors, {29, 50});
    });

    test('never more than two, however the game is played', () async {
      final invitation = await load();
      var shown = 0;

      // Out of order, with replays, and over three restarts: every level is
      // open, so a player can skip ahead, and a player who loves the game
      // plays it again.
      final orders = [
        [for (var level = 50; level >= 1; level--) level],
        [for (var level = 1; level <= 50; level++) level],
        [29, 29, 50, 50, 29, 50],
      ];
      for (final order in orders) {
        final session = shown == 0 ? invitation : await load();
        for (final level in order) {
          if (await session.claimAfterFinishing(level)) {
            shown += 1;
          }
        }
      }

      expect(shown, 2);
      expect((await load()).shown, {29, 50});
    });
  });

  group('memory', () {
    test('a replay does not invite again', () async {
      final invitation = await load();

      expect(await invitation.claimAfterFinishing(29), isTrue);
      expect(await invitation.claimAfterFinishing(29), isFalse);
      expect(await invitation.claimAfterFinishing(29), isFalse);
    });

    test(
      'an invitation shown and dismissed stays spent after a restart',
      () async {
        final before = await load();
        expect(await before.claimAfterFinishing(29), isTrue);
        // Dismissing is the screen putting it away; what outlives the screen is
        // that it was shown, which was written before it appeared.

        final after = await load();

        expect(after.isDueAfter(29), isFalse);
        expect(await after.claimAfterFinishing(29), isFalse);
        expect(
          after.isDueAfter(50),
          isTrue,
          reason: 'A player who says no at 29 is still asked at 50, once.',
        );
      },
    );

    test('an invitation it could not write down is not shown', () async {
      SharedPreferencesAsyncPlatform.instance = _BrokenPreferences(
        writeFails: true,
      );
      final invitation = await load();

      expect(await invitation.claimAfterFinishing(29), isFalse);
      expect(
        await invitation.claimAfterFinishing(29),
        isFalse,
        reason: 'Not retried either: once per session at the very most.',
      );
    });

    test('kept under its own key, apart from progress', () async {
      final preferences = SharedPreferencesAsync();
      final progress = LocalProgressRepository(preferences);
      final solved = ProgressState.empty()
          .complete('starter-014', 9)
          .complete('starter-050', 11);
      await progress.save(solved);
      final stored = await preferences.getString('courier_bot_progress_v1');

      final invitation = await load();
      await invitation.claimAfterFinishing(29);
      await invitation.claimAfterFinishing(50);

      expect(
        await preferences.getString('courier_bot_progress_v1'),
        stored,
        reason:
            'Widening the progress schema could erase somebody\'s game '
            '(D-022); the invitation must not write to it at all.',
      );
      expect(
        (await progress.load()).toJson(),
        solved.toJson(),
        reason: 'Progress still loads, at the version it was saved with.',
      );
      expect(await preferences.getKeys(), {
        'courier_bot_progress_v1',
        'courier_bot_review_invitation_v1',
      });
      expect(
        await preferences.getStringList('courier_bot_review_invitation_v1'),
        ['29', '50'],
      );
    });

    test('corrupt invitation memory cannot touch progress', () async {
      final preferences = SharedPreferencesAsync();
      final progress = LocalProgressRepository(preferences);
      final solved = ProgressState.empty().complete('starter-001', 3);
      await progress.save(solved);
      await preferences.setString(
        'courier_bot_review_invitation_v1',
        'not a list',
      );

      expect(
        await ReviewInvitation.load(preferences, url: _listing, open: opener),
        isNull,
      );
      expect((await progress.load()).toJson(), solved.toJson());
    });
  });

  group('the link', () {
    test('opens the listing it was built with', () async {
      final invitation = await load();

      expect(await invitation.openListing(), isTrue);
      expect(opened, [Uri.parse(_listing)]);
    });

    test('a link that fails to open does not throw', () async {
      final invitation = (await ReviewInvitation.load(
        SharedPreferencesAsync(),
        url: _listing,
        open: (_) async => throw StateError('no browser'),
      ))!;

      expect(await invitation.openListing(), isFalse);
    });
  });
}

/// Storage that fails the way a full or locked-down browser profile does.
final class _BrokenPreferences extends InMemorySharedPreferencesAsync {
  _BrokenPreferences({this.readFails = false, this.writeFails = false})
    : super.empty();

  final bool readFails;
  final bool writeFails;

  @override
  Future<List<String>?> getStringList(
    String key,
    SharedPreferencesOptions options,
  ) async {
    if (readFails) {
      throw StateError('storage unavailable');
    }
    return super.getStringList(key, options);
  }

  @override
  Future<bool> setStringList(
    String key,
    List<String> value,
    SharedPreferencesOptions options,
  ) async {
    if (writeFails) {
      throw StateError('storage full');
    }
    return super.setStringList(key, value, options);
  }
}
