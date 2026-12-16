import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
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

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  // The list draws a padlock and "Opens tomorrow" on a level the clock has not
  // reached. The Next button used to walk straight past that: finishing the
  // last open level opened the next one today.
  Future<GameScreen> openedFrom(WidgetTester tester, int index) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final progression = await ProgressionController.create(
      catalog: LevelCatalog([_level('one'), _level('two'), _level('three')]),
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

    await tester.tap(find.text(progression.catalog[index].title));
    await tester.pumpAndSettle();

    return tester.widget<GameScreen>(find.byType(GameScreen));
  }

  testWidgets('the last open level offers no Next', (tester) async {
    final screen = await openedFrom(tester, 1);

    expect(
      screen.onNext,
      isNull,
      reason: 'Level three opens tomorrow, so nothing may lead into it today.',
    );
  });

  testWidgets('a level with an open one after it still offers Next', (
    tester,
  ) async {
    final screen = await openedFrom(tester, 0);

    expect(screen.onNext, isNotNull);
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
