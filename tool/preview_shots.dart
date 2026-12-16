// Developer-only screenshot tool. Not part of the automated CI test suite.
//
// Usage:
//   flutter test --update-goldens tool/preview_shots.dart
//
// Renders representative screens and play states into tool/shots/*.png so
// visual changes can be reviewed without a device or emulator.
import 'dart:io';

import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/presentation/board_sprites.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:courier_bot/l10n/languages.dart';
import 'package:courier_bot/levels/level_select_screen.dart';
import 'package:courier_bot/persistence/progress_repository.dart';
import 'package:courier_bot/persistence/progress_state.dart';
import 'package:courier_bot/progression/progression_controller.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'visual_design_studies.dart';

Future<void> _loadFonts() async {
  // Resolve the Roboto/MaterialIcons bundled with the active Flutter SDK so
  // rendered text is real text instead of the test placeholder font.
  final binDir = File(Platform.resolvedExecutable).parent; // <sdk>/bin
  final fonts = Directory(
    '${binDir.parent.parent.parent.path}/artifacts/material_fonts',
  );
  if (!fonts.existsSync()) {
    return;
  }
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = File('${fonts.path}/$file').readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await load('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf']);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
  // flutter_test falls back to a placeholder font that paints boxes. Point that
  // family at Roboto so styles without an explicit family render real text.
  await load('FlutterTest', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf']);
}

LevelDefinition _level(String id) {
  const loader = LevelLoader();
  // Synchronous on purpose: real I/O never completes inside testWidgets' fake
  // async zone.
  final path = LevelCatalog.allPaths.firstWhere(
    (path) => path.endsWith('$id.json'),
  );
  final source = File(path).readAsStringSync();
  return loader.decode(source, sourceName: id);
}

LevelDefinition _wallCollisionLevel() => LevelDefinition(
  schemaVersion: 2,
  id: 'collision-review',
  packId: 'review',
  title: 'Wall collision',
  instruction: 'The next forward command hits the wall.',
  width: 4,
  height: 3,
  robotStart: GridPosition(1, 1),
  robotDirection: Direction.east,
  parcelPosition: GridPosition(3, 0),
  dockPosition: GridPosition(3, 2),
  walls: {GridPosition(2, 1)},
  allowedCommands: {RobotCommand.forward, RobotCommand.action},
  instructionLimit: 1,
  procedureSlots: 0,
  parCommands: 1,
);

class _MemoryProgress implements ProgressRepository {
  _MemoryProgress(this._state);

  ProgressState _state;

  @override
  Future<ProgressState> load() async => _state;

  @override
  Future<void> save(ProgressState progress) async => _state = progress;
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);
  // The sheets decode once per process and BoardSprites caches them, so every
  // shot below is taken with the art present. Without this the shots pump for
  // 32ms, the async load never lands, and the previews show the fallback fill
  // while the app shows the paper.
  setUpAll(BoardSprites.load);

  Future<void> shot(WidgetTester tester, String name) {
    return expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('shots/$name.png'),
    );
  }

  void sizePhone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Future<void> pumpGame(
    WidgetTester tester,
    LevelDefinition level, {
    int levelNumber = 1,
  }) async {
    sizePhone(tester);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        // Every label on these screens is looked up through the localisations,
        // so the first Text throws without them -- which is how this tool came
        // to be unrunnable. tool/store_shots.dart carries the same three lines
        // and the same reason. English, because the shots are read in English.
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: GameScreen(
          level: level,
          levelNumber: levelNumber,
          levelCount: LevelCatalog.allPaths.length,
          onCompleted: (_) async {},
          onNext: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
  }

  Future<void> tapCommand(
    WidgetTester tester,
    String label, [
    int times = 1,
  ]) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.text(label).last);
      await tester.pump();
    }
    // Material cross-fades a button's colours over ~200ms when it becomes
    // enabled. Without this the shot catches Run half-way out of its disabled
    // ink -- a dark label on the accent fill, which looks exactly like a
    // contrast bug and is not one.
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> stepForward(WidgetTester tester, [int times = 1]) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.byTooltip('Step forward one instruction'));
      // The first frame starts the ticker; the second advances past the whole
      // step animation, so the shot shows the settled board rather than the
      // pose it was leaving.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  testWidgets('level 1, nothing programmed yet', (tester) async {
    await pumpGame(tester, _level('starter-001'));
    await shot(tester, '01-level-start');
  });

  testWidgets('level 1, paused mid-program', (tester) async {
    await pumpGame(tester, _level('starter-001'));
    await tapCommand(tester, 'Forward');
    await tapCommand(tester, 'Pick / Drop');
    await tapCommand(tester, 'Forward', 2);
    await tapCommand(tester, 'Pick / Drop');
    await stepForward(tester, 3);
    await shot(tester, '02-stepping');
  });

  testWidgets('level 1, delivery complete', (tester) async {
    await pumpGame(tester, _level('starter-001'));
    await tapCommand(tester, 'Forward');
    await tapCommand(tester, 'Pick / Drop');
    await tapCommand(tester, 'Forward', 2);
    await tapCommand(tester, 'Pick / Drop');
    await stepForward(tester, 5);
    await tester.pump(const Duration(milliseconds: 400));
    await shot(tester, '03-complete');
  });

  testWidgets('wall collision, debris in flight', (tester) async {
    await pumpGame(tester, _wallCollisionLevel(), levelNumber: 3);
    await tapCommand(tester, 'Forward');
    await tester.tap(find.byTooltip('Step forward one instruction'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 105));
    await shot(tester, '04-collision-mid');
  });

  testWidgets('wall collision, damaged robot settles', (tester) async {
    await pumpGame(tester, _wallCollisionLevel(), levelNumber: 3);
    await tapCommand(tester, 'Forward');
    await stepForward(tester);
    await shot(tester, '04-blocked');
  });

  testWidgets('level 1, driven off the edge of the board', (tester) async {
    await pumpGame(tester, _level('starter-001'));
    await tapCommand(tester, 'Forward', 4);
    await stepForward(tester, 4);
    await shot(tester, '09-edge-block');
  });

  testWidgets('level 7, procedure editor', (tester) async {
    await pumpGame(tester, _level('starter-007'), levelNumber: 7);
    // Forward first, not Pick: the parcel no longer sits under the robot
    // (D-042), so a program that opens with Pick opens with an error panel.
    await tapCommand(tester, 'Forward');
    await tapCommand(tester, 'Call P1', 3);
    await tapCommand(tester, 'Pick / Drop');
    await shot(tester, '05-procedure');
  });

  testWidgets('level 8, a mid-size board mid-program', (tester) async {
    // Was "the widest board" and pointed at starter-008 for that reason. No
    // board is wide any more -- the catalogue is square or taller -- so this
    // now shows what it always actually showed: a board with a part-filled
    // main and an empty procedure.
    await pumpGame(tester, _level('starter-008'), levelNumber: 8);
    await tapCommand(tester, 'Forward');
    await tapCommand(tester, 'Call P1');
    await tapCommand(tester, 'Left');
    await shot(tester, '06-mid-board');
  });

  testWidgets('level 12, ice in both directions', (tester) async {
    // Commands queued but not run. With the parcel off the robot's cell the
    // first Forward slides the length of the rink, and every stopping point is
    // a wall -- so a stepped shot is a red panel, and what this is meant to
    // show is the terrain.
    await pumpGame(tester, _level('starter-012'), levelNumber: 12);
    await tapCommand(tester, 'Forward', 2);
    await shot(tester, '10-ice');
  });

  testWidgets('level 19, ice and belts together', (tester) async {
    await pumpGame(tester, _level('starter-019'), levelNumber: 19);
    await tapCommand(tester, 'Forward', 2);
    await shot(tester, '11-depot');
  });

  testWidgets('level 22, a panel part-way broken', (tester) async {
    await pumpGame(tester, _level('starter-022'), levelNumber: 22);
    await tapCommand(tester, 'Forward', 4);
    await shot(tester, '12-balloon');
  });

  testWidgets('level 10, a spider dodging behind the robot', (tester) async {
    await pumpGame(tester, _level('starter-010'), levelNumber: 10);
    await tapCommand(tester, 'Pick / Drop');
    await tapCommand(tester, 'Call P1', 3);
    await tapCommand(tester, 'Pick / Drop');
    // The row is reached by its name, not by "P1  0/4": the name and the
    // count have been two labels since the counts became plural-aware, and a
    // finder for the old combined string is what left this scene unrenderable.
    await tester.tap(find.text('P1').last);
    await tester.pump();
    await tapCommand(tester, 'Forward');
    await tapCommand(tester, 'Right');
    await tapCommand(tester, 'Forward');
    await tapCommand(tester, 'Left');
    // Action, Call, F, R, F, L, Call, F: the robot arrives on the second
    // spider's square and the spider ends up on the one it just left.
    await stepForward(tester, 8);
    await shot(tester, '13-critter');
  });

  testWidgets('level 13, the hint folded away', (tester) async {
    await pumpGame(tester, _level('starter-013'), levelNumber: 13);
    await shot(tester, '14-hint-folded');
  });

  testWidgets('level 13, pointed at the hint after two minutes', (
    tester,
  ) async {
    await pumpGame(tester, _level('starter-013'), levelNumber: 13);
    await tapCommand(tester, 'Pick / Drop');
    await tapCommand(tester, 'Forward');
    await tester.pump(const Duration(minutes: 2));
    await shot(tester, '15-hint-nudge');
  });

  testWidgets('level 13, the hint opened', (tester) async {
    await pumpGame(tester, _level('starter-013'), levelNumber: 13);
    await tester.tap(find.text('Hint'));
    await tester.pumpAndSettle();
    await shot(tester, '16-hint-open');
  });

  testWidgets('small screen at a large text scale', (tester) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(
          (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: 1.3,
            maxScaleFactor: 1.3,
            child: child!,
          ),
        ),
        home: GameScreen(
          level: _level('starter-005'),
          levelNumber: 5,
          levelCount: LevelCatalog.allPaths.length,
          onCompleted: (_) async {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    await tapCommand(tester, 'Pick / Drop');
    await shot(tester, '08-small-large-text');
  });

  testWidgets('level select', (tester) async {
    sizePhone(tester);
    const loader = LevelLoader();
    final levels = [
      for (final path in LevelCatalog.allPaths)
        loader.decode(File(path).readAsStringSync(), sourceName: path),
    ];
    final progression = await ProgressionController.create(
      catalog: LevelCatalog(levels),
      repository: _MemoryProgress(
        ProgressState(
          completedLevelIds: {'starter-001', 'starter-002', 'starter-003'},
          // Every count here is the level's par, because that is the only
          // count a solved level can have: a limit is exactly the length of
          // the shortest program, so there is no room to write a longer one.
          bestCommandCounts: {
            'starter-001': 5,
            'starter-002': 7,
            'starter-003': 10,
          },
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: LevelSelectScreen(
          progression: progression,
          language: LocaleController(SharedPreferencesAsync()),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
    await shot(tester, '07-level-select');
  });

  Future<void> pumpStudy(
    WidgetTester tester,
    Widget child, {
    bool largeText = false,
  }) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(
          largeText
              ? (context, child) => MediaQuery.withClampedTextScaling(
                  minScaleFactor: 1.3,
                  maxScaleFactor: 1.3,
                  child: child!,
                )
              : null,
        ),
        home: Scaffold(body: child),
      ),
    );
    await tester.pump(const Duration(milliseconds: 32));
  }

  testWidgets('future cells remain distinct at 29dp', (tester) async {
    await pumpStudy(tester, const FutureTileVocabularyStudy());
    await shot(tester, '17-future-cell-vocabulary');
  });

  testWidgets('three-row program fits 360x640 at 1.3x text', (tester) async {
    await pumpStudy(tester, const ThreeRowProgramStudy(), largeText: true);
    await shot(tester, '18-three-row-program');
  });

  testWidgets('status line carries parcel and charge together', (tester) async {
    await pumpStudy(tester, const DualStatusLineStudy(), largeText: true);
    await shot(tester, '19-dual-status-line');
  });

  testWidgets('wide low board uses one lower reserve', (tester) async {
    await pumpStudy(tester, const WideBoardStageStudy());
    await shot(tester, '20-wide-low-board');
  });

  testWidgets('shipped board materials and ambient objects', (tester) async {
    await pumpStudy(
      tester,
      BoardMaterialInventoryStudy(sprites: await BoardSprites.load()),
    );
    await shot(tester, '21-board-material-inventory');
  });

  testWidgets('future specialized cells at review scale', (tester) async {
    await pumpStudy(tester, const SpecializedTileDetailStudy());
    await shot(tester, '22-specialized-cell-details');
  });

  testWidgets('level 50, two turntables', (tester) async {
    // The newest mechanic (D-059) had no shot, so the one board the eye has
    // to read discs on was outside the review surface. Also the level the
    // decoration rule is most likely to spoil: two discs on a 5x5.
    await pumpGame(tester, _level('starter-050'), levelNumber: 50);
    await shot(tester, '23-turntables');
  });
}
