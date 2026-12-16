import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/l10n/languages.dart';
import 'package:courier_bot/levels/level_select_screen.dart';
import 'package:courier_bot/persistence/progress_repository.dart';
import 'package:courier_bot/persistence/progress_state.dart';
import 'package:courier_bot/progression/progression_controller.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:courier_bot/l10n/app_localizations_en.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  // Levels accrue one per calendar day (D-023). The list told every locked one
  // that it opened tomorrow, which is true of exactly the first.
  test('the wait is counted in days, not repeated', () async {
    final progression = await ProgressionController.create(
      catalog: LevelCatalog([
        _level('one'),
        _level('two'),
        _level('three'),
        _level('four'),
      ]),
      repository: _MemoryProgressRepository(),
      unlockedCount: 2,
    );

    expect(progression.daysUntilUnlock(0), isNull, reason: 'already open');
    expect(progression.daysUntilUnlock(1), isNull, reason: 'already open');
    expect(progression.daysUntilUnlock(2), 1);
    expect(progression.daysUntilUnlock(3), 2);
    expect(progression.daysUntilUnlock(4), isNull, reason: 'past the end');
  });

  test('the phrasing follows the count', () {
    final english = AppLocalizationsEn();
    expect(opensIn(english, 1), 'Opens tomorrow');
    expect(opensIn(english, 2), 'Opens in 2 days');
    expect(opensIn(english, 17), 'Opens in 17 days');
  });

  testWidgets('the list says a different day for each locked level', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final progression = await ProgressionController.create(
      catalog: LevelCatalog([
        _level('one'),
        _level('two'),
        _level('three'),
        _level('four'),
      ]),
      repository: _MemoryProgressRepository(),
      unlockedCount: 2,
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: LevelSelectScreen(
          progression: progression,
          language: LocaleController(SharedPreferencesAsync()),
        ),
      ),
    );

    expect(find.text('Opens tomorrow'), findsOneWidget);
    expect(find.text('Opens in 2 days'), findsOneWidget);
  });
}

LevelDefinition _level(String id) {
  return LevelDefinition(
    schemaVersion: 2,
    id: id,
    packId: 'test',
    title: id,
    instruction: 'Test level.',
    width: 3,
    height: 3,
    robotStart: const GridPosition(0, 0),
    robotDirection: Direction.east,
    parcelPosition: const GridPosition(0, 0),
    dockPosition: const GridPosition(2, 0),
    walls: {},
    allowedCommands: {RobotCommand.forward, RobotCommand.action},
    instructionLimit: 3,
    procedureSlots: 0,
    parCommands: 3,
  );
}

class _MemoryProgressRepository implements ProgressRepository {
  ProgressState saved = ProgressState.empty();

  @override
  Future<ProgressState> load() async => saved;

  @override
  Future<void> save(ProgressState progress) async {
    saved = progress;
  }
}
