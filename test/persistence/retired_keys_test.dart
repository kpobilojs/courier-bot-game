import 'package:courier_bot/analytics/consent.dart';
import 'package:courier_bot/l10n/languages.dart';
import 'package:courier_bot/persistence/local_progress_repository.dart';
import 'package:courier_bot/persistence/progress_state.dart';
import 'package:courier_bot/persistence/retired_keys.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('what the daily accrual kept is removed, and nothing else', () async {
    // As a device that ran a build from before D-080 has it.
    final preferences = SharedPreferencesAsync();
    await preferences.setString(
      'courier_bot_first_seen_v1',
      DateTime(2026, 9, 2).toIso8601String(),
    );
    await preferences.setBool('courier_bot_url_unlock_v1', true);
    // And everything the privacy page says the game keeps.
    final progress = LocalProgressRepository(preferences);
    await progress.save(
      ProgressState(
        completedLevelIds: {'starter-001'},
        bestCommandCounts: {'starter-001': 5},
      ),
    );
    final consent = ConsentStore(preferences);
    expect(await consent.write(ConsentChoice.allowed), isTrue);
    await preferences.setString('courier_bot_language_v1', 'de');
    await preferences.setStringList('courier_bot_review_invitation_v1', ['29']);

    await RetiredKeys.remove(preferences);

    expect(await preferences.getString('courier_bot_first_seen_v1'), isNull);
    expect(await preferences.getBool('courier_bot_url_unlock_v1'), isNull);
    expect((await progress.load()).completedLevelIds, {'starter-001'});
    expect((await progress.load()).bestCommandCounts, {'starter-001': 5});
    expect(await consent.read(), ConsentChoice.allowed);
    expect(
      (await LocaleController.create(preferences)).value,
      const Locale('de'),
    );
    expect(
      await preferences.getStringList('courier_bot_review_invitation_v1'),
      ['29'],
    );
  });

  test('storage that cannot be reached does not stop the launch', () async {
    SharedPreferencesAsyncPlatform.instance = _Unavailable();
    await expectLater(RetiredKeys.remove(SharedPreferencesAsync()), completes);
  });
}

/// Storage that fails every call, as a private window or a cleared profile
/// can.
final class _Unavailable extends SharedPreferencesAsyncPlatform {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      Future<Never>.error(StateError('storage is unavailable'));
}
