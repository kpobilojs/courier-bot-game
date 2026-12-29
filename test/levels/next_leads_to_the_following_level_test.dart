import 'dart:io';

import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:courier_bot/l10n/languages.dart';
import 'package:courier_bot/l10n/level_text.dart';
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

  // Every level is open from the first launch (D-080), so Next leads from each
  // level to the one after it, and only the last has nowhere to go.
  Future<GameScreen> openedFrom(WidgetTester tester, int index) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final progression = await ProgressionController.create(
      catalog: LevelCatalog([_level('one'), _level('two'), _level('three')]),
      repository: _MemoryProgressRepository(),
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

  testWidgets('the last level opens from the list and offers no Next', (
    tester,
  ) async {
    final screen = await openedFrom(tester, 2);

    expect(screen.levelNumber, 3);
    expect(screen.onNext, isNull, reason: 'There is no level after it.');
  });

  for (final index in [0, 1]) {
    testWidgets('level ${index + 1} offers Next', (tester) async {
      final screen = await openedFrom(tester, index);

      expect(screen.onNext, isNotNull);
    });
  }

  testWidgets('with nothing solved, the last level of the real catalogue opens '
      'from the list', (tester) async {
    // The catalogue above is three levels long. This one is the one that
    // ships, so a gate that came back, at whatever count, shows here.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();

    final catalog = LevelCatalog([
      for (final path in LevelCatalog.allPaths)
        const LevelLoader().decode(
          File(path).readAsStringSync(),
          sourceName: path,
        ),
    ]);
    final progression = await ProgressionController.create(
      catalog: catalog,
      repository: _MemoryProgressRepository(),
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
    await tester.pumpAndSettle();

    final en = lookupAppLocalizations(const Locale('en'));
    final number = catalog.length;
    final level = catalog[number - 1];
    final card = find.bySemanticsLabel(
      en.levelCardNotSolved(
        number,
        localisedLevelTitle(en, level.id) ?? level.title,
      ),
    );
    await tester.scrollUntilVisible(
      card,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester.getSemantics(card),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: true),
    );

    await tester.tap(card);
    await tester.pumpAndSettle();

    final screen = tester.widget<GameScreen>(find.byType(GameScreen));
    expect(screen.level.id, level.id);
    expect(screen.levelNumber, number);
    expect(screen.onNext, isNull, reason: 'There is no level after it.');
    semantics.dispose();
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
