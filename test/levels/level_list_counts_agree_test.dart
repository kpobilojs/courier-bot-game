import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:courier_bot/l10n/languages.dart';
import 'package:courier_bot/levels/level_catalog.dart';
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

/// The level list's two counts, "{count} slots" and "Opens in {days} days",
/// were a number spliced into one fixed sentence. English never showed the
/// seam, because no level has one slot and a level one day away says "Opens
/// tomorrow". Russian did: "3 ячеек" and "4 ячеек" on two of the levels open
/// on the first day. Arabic said "خانة", the singular, for three to ten slots,
/// and "أيام", the plural for three to ten, for two days and for eleven or
/// more.
///
/// Both are plurals now, and the forms are written out here rather than
/// derived: the only way to know a form is right is to have read it. No layout
/// is measured: a count beside Arabic words was never out of order, and a test
/// that cannot fail is not cover.
void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  Future<AppLocalizations> load(String code) =>
      AppLocalizations.delegate.load(Locale(code));

  group('slot badge', () {
    test('en', () async {
      final text = await load('en');
      expect(text.tagSlots(1), '1 slot');
      expect(text.tagSlots(3), '3 slots');
    });

    test('ru: one, few and many', () async {
      final text = await load('ru');
      expect(text.tagSlots(3), '3 ячейки');
      expect(text.tagSlots(4), '4 ячейки');
      expect(text.tagSlots(5), '5 ячеек');
      expect(text.tagSlots(11), '11 ячеек');
      expect(text.tagSlots(21), '21 ячейка');
    });

    test('ar: two in words, three to ten plural, eleven on singular', () async {
      final text = await load('ar');
      expect(text.tagSlots(2), 'خانتان');
      expect(text.tagSlots(3), '3 خانات');
      expect(text.tagSlots(10), '10 خانات');
      expect(text.tagSlots(11), '11 خانة');
    });
  });

  group('days until a level opens', () {
    test('ru', () async {
      final text = await load('ru');
      expect(opensIn(text, 2), 'Откроется через 2 дня');
      expect(opensIn(text, 5), 'Откроется через 5 дней');
      expect(opensIn(text, 21), 'Откроется через 21 день');
      expect(opensIn(text, 24), 'Откроется через 24 дня');
    });

    test('ar: two is one word, eleven takes the accusative', () async {
      final text = await load('ar');
      expect(opensIn(text, 2), 'يفتح بعد يومين');
      expect(opensIn(text, 3), 'يفتح بعد 3 أيام');
      expect(opensIn(text, 11), 'يفتح بعد 11 يومًا');
    });
  });

  testWidgets('the Russian level list shows both counts in agreement', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final progression = await ProgressionController.create(
      catalog: LevelCatalog([
        _level('one', slots: 3),
        _level('two', slots: 5),
        _level('three', slots: 3),
        _level('four', slots: 3),
      ]),
      repository: _MemoryProgressRepository(),
      unlockedCount: 2,
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ru'),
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

    expect(find.text('3 ячейки'), findsOneWidget);
    expect(find.text('5 ячеек'), findsOneWidget);
    expect(find.text('Откроется завтра'), findsOneWidget);
    expect(find.text('Откроется через 2 дня'), findsOneWidget);
  });
}

LevelDefinition _level(String id, {required int slots}) {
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
    instructionLimit: slots,
    procedureSlots: 0,
    parCommands: slots,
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
