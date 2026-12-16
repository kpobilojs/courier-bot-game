// Renders the Chrome Web Store images.
//
//   flutter test tool/store_shots.dart
//
// It writes the files itself rather than through `matchesGoldenFile`, so the
// run always writes and `--update-goldens` is not needed (it is harmless).
//
// Five files in tool/store/: four 1280x800 screenshots and the 440x280 small
// promo tile, which the store requires as well.
//
// The store wants 1280x800, which is the shape of a desktop browser tab — the
// only shape a Chrome extension is ever seen in. Rendering them from the real
// app rather than mocking them up means a screenshot cannot promise something
// the game does not do.
//
// They are drawn one pixel to the dp, as that tab draws the game, so the keys
// keep the proportions they have on a phone (the owner's choice of
// 2026-09-17). In that tab the game screen stands its board beside the column
// (D-070), and the three game shots check that it does.
//
// Each shot asserts the state it is meant to show before it is taken. That
// mattered most when the screen said "Main is full" over everything else it
// had to report: every level's slots are exactly as long as its shortest
// program (D-026), so a finished program always carried that notice, and a
// shot could quietly become a warning rather than a selling image. D-075 put
// the news before the advice, so the notice now appears only when the console
// has nothing of its own to say -- but the assertions stay, because what a
// selling image shows is still not something to discover after publication.
//
// The screenshots name a level number and the catalogue size ("Level 50 of
// 50"), so they go stale whenever the catalogue grows. Re-render them then. The
// promo tile carries no number for that reason.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:courier_bot/game/application/game_session.dart';
import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:courier_bot/game/presentation/board_sprites.dart';
import 'package:courier_bot/game/presentation/board_view.dart';
import 'package:courier_bot/game/presentation/game_arrangement.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/game/presentation/screen_layout.dart';
import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:courier_bot/l10n/languages.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:courier_bot/levels/level_select_screen.dart';
import 'package:courier_bot/persistence/access_clock.dart';
import 'package:courier_bot/persistence/progress_repository.dart';
import 'package:courier_bot/persistence/progress_state.dart';
import 'package:courier_bot/progression/progression_controller.dart';
import 'package:courier_bot/theme/courier_colors.dart';
import 'package:courier_bot/theme/courier_layout.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:courier_bot/theme/material_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

Future<void> _loadFonts() async {
  final binDir = File(Platform.resolvedExecutable).parent;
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
  await load('FlutterTest', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf']);
}

class _Progress implements ProgressRepository {
  _Progress(this._state);
  ProgressState _state;
  @override
  Future<ProgressState> load() async => _state;
  @override
  Future<void> save(ProgressState progress) async => _state = progress;
}

/// A board cell in a game screenshot must be bigger than this: the most a cell
/// may ever be in the column (D-070), in dp, which are pixels here.
///
/// A board beside the column is only worth a desktop screenshot if it is
/// bigger than the column could have shown it. At 1280x800 each of the three
/// boards has 616 dp beside the column, and level 42's six columns come to
/// 103 dp a cell, the smallest of them. The cell is the board's box along its
/// longer side divided by the level's longer side, so a shot moved to a longer
/// board or drawn in a smaller view fails here: at the 1068 dp view this tool
/// once used, levels 50 and 42 come to 81 and 67.
const _minimumCell = ScreenLayout.maxCell;

/// The size each file has to be for the store field it goes in.
///
/// Written out here rather than read back from the test view: each test sets
/// its view as well, and a check against the view would pass a frame of any
/// size the view was changed to, including one the store rejects.
const _storeSizes = {
  '01-program': Size(1280, 800),
  '02-levels': Size(1280, 800),
  '03-blocked': Size(1280, 800),
  '04-terrain': Size(1280, 800),
  '05-promo-small': Size(440, 280),
};

LevelDefinition _decode(String path) =>
    const LevelLoader().decode(File(path).readAsStringSync(), sourceName: path);

/// A level by id, with the number the player sees for it.
///
/// By id rather than by position: `starter-014` is level 29 (D-055), and a
/// shot that asked for "level 34" would silently change subject the next time
/// the catalogue is reordered.
(LevelDefinition, int) _level(String id) {
  final index = LevelCatalog.allPaths.indexWhere(
    (path) => path.endsWith('/$id.json'),
  );
  if (index < 0) {
    throw StateError('$id is not in the catalogue');
  }
  return (_decode(LevelCatalog.allPaths[index]), index + 1);
}

/// [rgba] as a 24-bit PNG: 8-bit RGB, no alpha channel.
///
/// The store's image fields take "JPEG or 24-bit PNG (no alpha)", and Flutter's
/// own encoder -- what `matchesGoldenFile` writes -- always writes RGBA. Every
/// frame here is painted on the opaque paper, so dropping the channel loses
/// nothing; a pixel that is not opaque means something is not on the paper,
/// and that stops the run rather than being flattened onto a guess.
///
/// Each row is written with the Paeth filter, which is what keeps a painted
/// board to a few hundred kilobytes rather than a few megabytes.
Uint8List _rgbPng(ByteData rgba, int width, int height) {
  const channels = 3;
  final stride = width * channels;
  final raw = Uint8List(height * (stride + 1));
  var previous = Uint8List(stride);
  for (var y = 0; y < height; y++) {
    final row = Uint8List(stride);
    for (var x = 0; x < width; x++) {
      final source = (y * width + x) * 4;
      if (rgba.getUint8(source + 3) != 255) {
        throw StateError('pixel ($x, $y) is not opaque');
      }
      for (var c = 0; c < channels; c++) {
        row[x * channels + c] = rgba.getUint8(source + c);
      }
    }
    final out = y * (stride + 1);
    raw[out] = 4; // Paeth
    for (var i = 0; i < stride; i++) {
      final a = i >= channels ? row[i - channels] : 0;
      final b = previous[i];
      final c = i >= channels ? previous[i - channels] : 0;
      final p = a + b - c;
      final pa = (p - a).abs();
      final pb = (p - b).abs();
      final pc = (p - c).abs();
      final predictor = pa <= pb && pa <= pc ? a : (pb <= pc ? b : c);
      raw[out + 1 + i] = (row[i] - predictor) & 0xFF;
    }
    previous = row;
  }

  final png = BytesBuilder(copy: false)
    ..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  void chunk(String type, List<int> data) {
    final body = Uint8List.fromList([...ascii.encode(type), ...data]);
    png
      ..add(_uint32(data.length))
      ..add(body)
      ..add(_uint32(_crc32(body)));
  }

  chunk(
    'IHDR',
    [..._uint32(width), ..._uint32(height), 8, 2, 0, 0, 0], // 8-bit RGB
  );
  chunk('IDAT', ZLibCodec(level: 9).encode(raw));
  chunk('IEND', const []);
  return png.takeBytes();
}

Uint8List _uint32(int value) =>
    (ByteData(4)..setUint32(0, value)).buffer.asUint8List();

final _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = c & 1 == 1 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc32(List<int> bytes) {
  var crc = 0xFFFFFFFF;
  for (final byte in bytes) {
    crc = _crcTable[(crc ^ byte) & 0xFF] ^ (crc >> 8);
  }
  return crc ^ 0xFFFFFFFF;
}

/// Decodes [file] back off the disk and holds it to what was captured.
///
/// AGENTS.md: an image in memory is not proof that the file written from it is
/// complete. So the bytes on disk are decoded by the engine, not by the code
/// that wrote them, and must come back at exactly the size the store asks for,
/// as 24-bit RGB, and pixel for pixel the frame that was captured.
Future<void> _checkWritten(
  File file,
  ByteData captured,
  int width,
  int height,
) async {
  final bytes = file.readAsBytesSync();
  final header = ByteData.sublistView(bytes, 16, 26);
  if (header.getUint8(8) != 8 || header.getUint8(9) != 2) {
    throw StateError('${file.path} is not 8-bit RGB');
  }
  final codec = await ui.instantiateImageCodec(bytes);
  final decoded = (await codec.getNextFrame()).image;
  codec.dispose();
  if (decoded.width != width || decoded.height != height) {
    throw StateError(
      '${file.path} decodes at ${decoded.width}x${decoded.height}, '
      'not ${width}x$height',
    );
  }
  final pixels = await decoded.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  );
  decoded.dispose();
  final a = pixels!.buffer.asUint8List(
    pixels.offsetInBytes,
    pixels.lengthInBytes,
  );
  final b = captured.buffer.asUint8List(
    captured.offsetInBytes,
    captured.lengthInBytes,
  );
  if (a.length != b.length) {
    throw StateError('${file.path} does not decode to the captured frame');
  }
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      throw StateError('${file.path} differs from the captured frame at $i');
    }
  }
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  setUpAll(_loadFonts);
  // The sheets decode once per process and BoardSprites caches them, so every
  // shot below is taken with the art present. Without this the shots pump for
  // 32ms, the async load never lands, and the previews show the fallback fill
  // while the app shows the paper.
  setUpAll(BoardSprites.load);

  // What `CourierBotApp` builds, minus progression and analytics: the
  // localisations (every label is looked up through them, and without them
  // the first `Text` throws) and the paper under the transparent scaffolds.
  // English, because the listing is.
  Widget shell(Widget home) => MaterialApp(
    debugShowCheckedModeBanner: false,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('en'),
    theme: CourierTheme.build(),
    builder: CourierTheme.surface(),
    home: home,
  );

  Future<void> shot(WidgetTester tester, String name) async {
    final required = _storeSizes[name];
    if (required == null) {
      throw StateError('$name has no store size in _storeSizes');
    }
    final captured = captureImage(find.byType(MaterialApp).evaluate().single);
    await tester.runAsync(() async {
      final image = await captured;
      final rgba = await image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      final file = File('tool/store/$name.png');
      file.writeAsBytesSync(_rgbPng(rgba!, image.width, image.height));
      await _checkWritten(
        file,
        rgba,
        required.width.toInt(),
        required.height.toInt(),
      );
      image.dispose();
    });
  }

  /// Sets the view to [physical] pixels, one to the dp: a desktop tab as it
  /// is, with the keys the size they are on a phone (D-070).
  void size(WidgetTester tester, Size physical) {
    tester.view.physicalSize = physical;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  /// Holds a game screen to what a 1280x800 tab shows (D-070): the column on
  /// the left, the board beside it on the right, and a console that fits.
  ///
  /// The board stands beside the column when that gives it the longer side,
  /// and at this size it does for every level these shots use. A console tall
  /// enough to tip that, or a shot taken in a smaller view, would put the
  /// phone's arrangement in a desktop listing, so both fail here rather than
  /// in a review of the picture.
  ///
  /// Beside the board the console may have everything under the hint, so
  /// nothing in it may scroll: a shot whose console scrolls has its last row
  /// tucked under the run bar, which is a frame from a window too small for
  /// the game, not a selling image. And the board must be bigger a cell than
  /// the column could ever have drawn it ([_minimumCell]), with its whole box
  /// in the frame.
  void expectRoom(WidgetTester tester, LevelDefinition level) {
    final arrangement = tester.renderObject<RenderGameArrangement>(
      find.byType(GameArrangement),
    );
    expect(arrangement.arrangement, BoardArrangement.horizontal);

    const gutter = GameArrangement.boardGutter;
    final frame =
        Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
    final header = tester.getRect(find.byType(AppBar));
    final console = tester.getRect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CourierMaterialSurface &&
            widget.tone == CourierSurfaceTone.shell,
      ),
    );
    final board = tester.getRect(find.byType(BoardView));
    // One column, the phone's width, from the top of the frame to its foot.
    for (final part in [header, console]) {
      expect(part.width, courierColumnWidth);
      expect(part.left, header.left);
    }
    expect(header.top, 0);
    expect(console.bottom, frame.bottom);
    // The board on its right, a gutter clear of it and of the frame's edges.
    expect(board.left, greaterThanOrEqualTo(header.right + gutter));
    expect(frame.deflate(gutter).intersect(board), board);

    final scrollables = find.descendant(
      of: find.byType(GameScreen),
      matching: find.byType(Scrollable),
    );
    expect(scrollables, findsWidgets);
    for (final element in scrollables.evaluate()) {
      final position = (element as StatefulElement).state as ScrollableState;
      expect(position.position.maxScrollExtent, 0);
    }
    final longer = math.max(level.width, level.height);
    expect(board.longestSide / longer, greaterThan(_minimumCell));
  }

  Future<LevelDefinition> openLevel(WidgetTester tester, String id) async {
    size(tester, const Size(1280, 800));
    final (level, number) = _level(id);
    await tester.pumpWidget(
      shell(
        GameScreen(
          level: level,
          levelNumber: number,
          levelCount: LevelCatalog.allPaths.length,
          onCompleted: (_) async {},
          onNext: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    return level;
  }

  /// Types [commands] as a player would, into the row whose rail reads [rail].
  ///
  /// A level without a procedure has one row and no rail title to tap.
  Future<void> write(
    WidgetTester tester,
    List<String> commands, {
    String? rail,
  }) async {
    if (rail != null) {
      await tester.tap(find.text(rail).first);
      await tester.pump();
    }
    for (final label in commands) {
      await tester.tap(find.text(label).last);
      await tester.pump();
    }
    // Material cross-fades a key's colours for ~200ms when it changes state.
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Steps the program [times] instructions and lets the board settle.
  ///
  /// Stepped, not run: a paused program keeps its current instruction on the
  /// accent face. While running, the pad and the strip are disabled, and the
  /// running slot's light glyph then sits on the disabled face -- a frame that
  /// reads as a contrast bug in a still image.
  Future<void> step(WidgetTester tester, int times) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.byTooltip('Step forward one instruction'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('01 a procedure being stepped through', (tester) async {
    // Level 50: the robot runs "forward twice" five times round a ring of
    // walls, and two plates turn it at the corners. One command short of
    // finished, so the row is not full and the line says where playback is.
    final level = await openLevel(tester, 'starter-050');
    await write(tester, rail: 'P1', ['Forward', 'Forward']);
    await write(tester, rail: 'MAIN', [
      'Call P1',
      'Pick / Drop',
      'Call P1',
      'Call P1',
      'Call P1',
      'Call P1',
    ]);
    await step(tester, 15);
    expect(find.text('Paused on step 15 of 16.'), findsOneWidget);
    expectRoom(tester, level);
    await shot(tester, '01-program');
  });

  testWidgets('02 the top of the level list, a few levels in', (tester) async {
    size(tester, const Size(1280, 800));
    final levels = [for (final path in LevelCatalog.allPaths) _decode(path)];
    // A first visit, a few levels in: the first [solvedCount] delivered, the
    // next one waiting. A first visit opens far more levels than the frame
    // holds, so no card in it can be a padlock -- a locked row in a selling
    // image reads as "you will be made to wait" before anybody has played.
    const solvedCount = 3;
    final solved = levels.take(solvedCount);
    final progression = await ProgressionController.create(
      catalog: LevelCatalog(levels),
      repository: _Progress(
        ProgressState(
          completedLevelIds: {for (final level in solved) level.id},
          bestCommandCounts: {
            for (final level in solved) level.id: level.parCommands,
          },
        ),
      ),
      unlockedCount: AccessClock.openAtFirstVisit,
    );
    await tester.pumpWidget(
      shell(
        LevelSelectScreen(
          progression: progression,
          language: LocaleController(SharedPreferencesAsync()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Not scrolled: the header's plaque, with the title and the progress bar,
    // is the top of the frame.
    final frame =
        Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
    bool inFrame(Finder finder) {
      final rect = tester.getRect(finder);
      return frame.intersect(rect) == rect;
    }

    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    expect(position.pixels, 0);
    expect(inFrame(find.text('Courier Bot')), isTrue);
    final bar = find.byType(LinearProgressIndicator);
    expect(inFrame(bar), isTrue);
    expect(
      tester.widget<LinearProgressIndicator>(bar).value,
      solvedCount / levels.length,
    );

    // Every solved level, and the one after them, wholly in the frame.
    final cards = find.byType(CourierPressSurface);
    Finder card(int index) =>
        find.ancestor(of: find.text(levels[index].title), matching: cards);
    for (var i = 0; i <= solvedCount; i++) {
      expect(inFrame(card(i)), isTrue, reason: 'level ${i + 1}');
    }
    expect(find.text('Solved'), findsNWidgets(solvedCount));
    expect(
      find.descendant(of: card(solvedCount), matching: find.text('Not solved')),
      findsOneWidget,
    );

    // No card the frame touches is locked, including one the frame's foot
    // cuts, which the finders below check as well for what the list has built
    // out of sight.
    //
    // Only the foot may cut a card, and only below its text. At one pixel to
    // the dp the list's cards are 102 dp apart and the seventh starts 24 dp
    // above the foot, so its rim shows: the list going on, as it does in the
    // tab. A cut through a card's title or its "Not solved" line would read
    // as a broken frame instead, so a change to the header or the cards that
    // moves the cut up into the text fails here.
    for (final element in cards.evaluate()) {
      final box = element.renderObject! as RenderBox;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      if (!frame.overlaps(rect)) {
        continue;
      }
      expect((element.widget as CourierPressSurface).enabled, isTrue);
      expect(
        Rect.fromLTRB(4, 4, frame.right - 4, rect.bottom).intersect(rect),
        rect,
        reason: 'a card cut by a side or the top of the frame',
      );
      if (rect.bottom > frame.bottom - 4) {
        final lines = find.descendant(
          of: find.byElementPredicate((candidate) => candidate == element),
          matching: find.byType(Text),
        );
        expect(lines, findsWidgets);
        for (final line in lines.evaluate()) {
          expect(
            tester.getRect(find.byElementPredicate((e) => e == line)).top,
            greaterThanOrEqualTo(frame.bottom),
            reason: 'a card cut through its text by the foot of the frame',
          );
        }
      }
    }
    expect(find.byIcon(Icons.lock_outline), findsNothing);
    expect(find.text('Opens tomorrow'), findsNothing);
    expect(find.textContaining('Opens in'), findsNothing);
    await shot(tester, '02-levels');
  });

  testWidgets('03 a run stopped, with the reason on the board', (tester) async {
    // Level 5: collect the parcel, then turn for the dock one row too early
    // and drive into the wall. A mistake the level is built to invite.
    final level = await openLevel(tester, 'starter-005');
    await write(tester, ['Left', 'Forward', 'Pick / Drop', 'Right', 'Forward']);
    await tester.tap(find.text('Run').last);
    await tester.pumpAndSettle(const Duration(seconds: 4));
    expect(
      find.text('Blocked: a wall or the board edge is ahead.'),
      findsOneWidget,
    );
    expectRoom(tester, level);
    await shot(tester, '03-blocked');
  });

  testWidgets('04 ice, belts and a balloon on one board', (tester) async {
    // Level 42: the first Forward slides the length of the ice, and the
    // procedure's Forward steps onto a belt that carries the robot down the
    // side of the yard. Paused there, with the balloon still ahead.
    final level = await openLevel(tester, 'starter-042');
    await write(tester, rail: 'P1', ['Right', 'Forward']);
    await write(tester, rail: 'MAIN', [
      'Forward',
      'Pick / Drop',
      'Call P1',
      'Call P1',
    ]);
    await step(tester, 5);
    expect(find.text('Paused on step 5 of 8.'), findsOneWidget);
    expectRoom(tester, level);
    await shot(tester, '04-terrain');
  });

  testWidgets('05 small promo tile', (tester) async {
    size(tester, const Size(440, 280));
    // Level 49, five steps into its shortest program: slid across the ice,
    // turned by the plate, carrying the parcel towards the dock. The session
    // is the game's own and the board is the game's own widget, so the tile
    // is the real art at a smaller cell rather than a drawing of it.
    final (level, _) = _level('starter-049');
    final session = GameSession(level: level);
    addTearDown(session.dispose);
    for (final command in [
      RobotCommand.forward,
      RobotCommand.forward,
      RobotCommand.forward,
      RobotCommand.action,
      RobotCommand.forward,
      RobotCommand.forward,
    ]) {
      session.addCommand(ProgramSection.main, command);
    }
    for (var i = 0; i < 5; i++) {
      session.stepForward();
    }
    // The session is driven directly, so nothing on screen says where it got
    // to. Held here instead: every command accepted, paused one short of the
    // end rather than stopped by a verdict, and the robot below the plate
    // with the parcel. A catalogue change that refuses a command or ends the
    // run early fails here rather than drawing an empty or damaged board.
    expect(session.authoredCommandCount, 6);
    expect(session.executedStepCount, 5);
    expect(session.totalStepCount, 6);
    expect(session.status, SessionStatus.pausedOnStep);
    expect(session.visitedPath.last, const GridPosition(4, 3));
    expect(session.visibleState.direction, Direction.south);
    expect(session.visibleState.carryingParcel, isTrue);

    await tester.pumpWidget(shell(_PromoTile(session: session)));
    await tester.pumpAndSettle();

    // The whole board on the paper: its box, which holds the frame and the
    // frame's shadow, a gutter in from every edge of the tile.
    const tile = Rect.fromLTWH(0, 0, 440, 280);
    final board = tester.getRect(find.byType(BoardView));
    expect(board.size, const Size.square(_PromoTile.board));
    expect(tile.deflate(_PromoTile.gutter).intersect(board), board);
    // And a title that reads: the plaque scales it down to fit, so this is
    // what is left of the 48 px a line it asked for. 30 is still 15 when the
    // store shows the tile at half size.
    final title = tester.getRect(find.text('Courier\nBot'));
    expect(title.height / 2, greaterThanOrEqualTo(30));
    expect(tile.deflate(_PromoTile.gutter).intersect(title), title);
    await shot(tester, '05-promo-small');
  });
}

/// The 440x280 tile: the title on the header's plaque, and a board.
///
/// No level number, no count and no tagline: a number is one more thing to go
/// stale when the catalogue grows, and a line of small type is the first thing
/// lost when a tile is drawn smaller than this. At half size the title still
/// reads.
///
/// Laid out in the tile's own pixels, one to the dp.
class _PromoTile extends StatelessWidget {
  const _PromoTile({required this.session});

  /// Paper between the tile's edge and anything on it, and between the plaque
  /// and the board.
  ///
  /// On every side of the board, which used to sit against the top of the
  /// tile with a finger's width of paper above it and to its right: at the
  /// size the store shows a tile that reads as a board running off the edge.
  static const gutter = 22.0;

  /// The side of the board's box: the tile's height less a gutter above and
  /// below. The frame is drawn a tenth of a cell inside the box, with its
  /// contact shadow in that margin, so there is more paper round the frame
  /// than [gutter].
  static const board = 280 - 2 * gutter;

  final GameSession session;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(gutter),
        child: Row(
          children: [
            Expanded(
              child: CourierMaterialSurface(
                radius: 14,
                rimWidth: 5,
                quiet: true,
                fasteners: true,
                shadowDepth: 4,
                padding: const EdgeInsets.fromLTRB(13, 18, 10, 22),
                // Scaled down to the plaque rather than wrapped: at a fixed
                // size "Courier" broke across two lines.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Courier\nBot',
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontSize: 48,
                      height: 1.0,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: gutter),
            SizedBox.square(
              dimension: board,
              child: BoardView(session: session),
            ),
          ],
        ),
      ),
    );
  }
}
