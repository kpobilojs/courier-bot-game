import 'package:courier_bot/app/app.dart';
import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/l10n/app_localizations_de.dart';
import 'package:courier_bot/l10n/app_localizations_en.dart';
import 'package:courier_bot/l10n/app_localizations_zh.dart';
import 'package:courier_bot/l10n/languages.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/persistence/progress_repository.dart';
import 'package:courier_bot/persistence/progress_state.dart';
import 'package:courier_bot/progression/progression_controller.dart';
import 'package:courier_bot/theme/script_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// The whole point of the globe: a player whose browser speaks a language they
/// do not read has to be able to leave that language without reading a word of
/// it.
void main() {
  // Opening the globe loads thirteen scripts' faces in the background, and the
  // engine announces each one when it lands. Loaded before any screen is up,
  // none lands after the last one is gone, which Flutter 3.50 fails a test for.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await ScriptFonts.ensureAll();
  });

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('the globe changes the language of the screen behind it', (
    tester,
  ) async {
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();

    // The device says English, and the game obeys.
    expect(find.text(AppLocalizationsEn().appTagline), findsOneWidget);

    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();

    // Every language is offered in its own script, so the sheet is readable
    // to someone who cannot read the screen it opened from.
    expect(find.text('中文'), findsOneWidget);
    expect(find.text('हिन्दी'), findsOneWidget);
    expect(find.text('العربية'), findsOneWidget);

    await tester.tap(find.text('中文'));
    await tester.pumpAndSettle();

    expect(find.text(AppLocalizationsZh().appTagline), findsOneWidget);
    expect(find.text(AppLocalizationsEn().appTagline), findsNothing);
  });

  testWidgets('the languages past the fold are reachable', (tester) async {
    // Thirteen rows do not fit a phone. The last of them is not decoration:
    // it is somebody's only readable language.
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();
    expect(find.text('Deutsch'), findsNothing, reason: 'below the fold');

    await tester.scrollUntilVisible(
      find.text('Deutsch'),
      200,
      // The sheet's own list. The level list behind it scrolls too, and
      // an ambiguous scrollable is not a scroll.
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('Deutsch'));
    await tester.pumpAndSettle();

    expect(find.text(AppLocalizationsDe().appTagline), findsOneWidget);
  });

  testWidgets('the language in use is the one ticked', (tester) async {
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();

    // English, the language the screen behind is already in.
    final ticked = tester.widget<ListTile>(
      find.ancestor(of: find.text('English'), matching: find.byType(ListTile)),
    );
    expect(ticked.trailing, isNotNull);
    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();

    final moved = tester.widget<ListTile>(
      find.ancestor(of: find.text('Español'), matching: find.byType(ListTile)),
    );
    expect(moved.trailing, isNotNull);
    expect(find.byIcon(Icons.check), findsOneWidget);
  });
}

Future<Widget> _app() async {
  final progression = await ProgressionController.create(
    catalog: LevelCatalog([_level]),
    repository: _NoProgress(),
  );

  return CourierBotApp(
    progression: progression,
    language: LocaleController(SharedPreferencesAsync()),
  );
}

final _level = LevelDefinition(
  schemaVersion: 2,
  id: 'starter-001',
  packId: 'starter',
  title: 'First delivery',
  instruction: 'Deliver the parcel.',
  width: 3,
  height: 1,
  robotStart: const GridPosition(0, 0),
  robotDirection: Direction.east,
  parcelPosition: const GridPosition(1, 0),
  dockPosition: const GridPosition(2, 0),
  walls: {},
  allowedCommands: {RobotCommand.forward, RobotCommand.action},
  instructionLimit: 5,
  procedureSlots: 0,
  parCommands: 5,
);

class _NoProgress implements ProgressRepository {
  @override
  Future<ProgressState> load() async => ProgressState.empty();

  @override
  Future<void> save(ProgressState progress) async {}
}
