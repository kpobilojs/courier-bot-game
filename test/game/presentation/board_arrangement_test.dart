import 'dart:io';
import 'dart:math' as math;

import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/board_view.dart';
import 'package:courier_bot/game/presentation/coach_arrow.dart';
import 'package:courier_bot/game/presentation/game_arrangement.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/game/presentation/screen_layout.dart';
import 'package:courier_bot/l10n/labels.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:courier_bot/theme/courier_layout.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:courier_bot/theme/material_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The owner's layout of 2026-09-17 (D-070).
///
/// The header, the hint and the console keep their phone sizes and share one
/// width; the board stands in the column on a phone and beside it on a desktop
/// tab, whichever gives it the bigger side, and holds that for the level.
void main() {
  LevelDefinition catalogue(String id) {
    final path = LevelCatalog.allPaths.firstWhere(
      (path) => path.endsWith('/$id.json'),
    );
    // Synchronous: real I/O never completes inside testWidgets' fake async.
    return const LevelLoader().decode(
      File(path).readAsStringSync(),
      sourceName: id,
    );
  }

  Future<void> open(
    WidgetTester tester,
    LevelDefinition level, {
    required Size window,
    bool boardOnLeading = BOARD_ON_LEADING,
    bool showDemo = false,
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = window;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(
          (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: child!,
          ),
        ),
        home: GameScreen(
          // A fresh state per level, so no session or held decision carries
          // over from the previous pump.
          key: ValueKey('${level.id} $window $locale $boardOnLeading'),
          level: level,
          levelNumber: 1,
          levelCount: 1,
          showDemo: showDemo,
          boardOnLeading: boardOnLeading,
          onCompleted: (_) async {},
        ),
      ),
    );
    // Not pumpAndSettle: the coach arrow bounces for as long as it points.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// One level per board shape: the arrangement is a function of the shape
  /// and of the console, and a level of the same shape asks the same question.
  Map<String, String> shapes() {
    final shapes = <String, String>{};
    for (final path in LevelCatalog.allPaths) {
      final level = const LevelLoader().decode(
        File(path).readAsStringSync(),
        sourceName: path,
      );
      final shape =
          '${level.width}x${level.height}'
          '${level.procedureEnabled ? ' P1' : ''}';
      shapes.putIfAbsent(shape, () => level.id);
    }
    return shapes;
  }

  BoardArrangement arrangement(WidgetTester tester) => tester
      .renderObject<RenderGameArrangement>(find.byType(GameArrangement))
      .arrangement;

  Rect board(WidgetTester tester) => tester.getRect(find.byType(BoardView));
  bool turned(WidgetTester tester) =>
      tester.widget<BoardView>(find.byType(BoardView)).turned;
  Rect header(WidgetTester tester) => tester.getRect(find.byType(AppBar));
  Rect hint(WidgetTester tester) => tester.getRect(
    find
        .ancestor(
          of: find.byIcon(Icons.lightbulb_outline),
          matching: find.byType(CourierQuietPanel),
        )
        .first,
  );
  Rect console(WidgetTester tester) => tester.getRect(
    find.byWidgetPredicate(
      (widget) =>
          widget is CourierMaterialSurface &&
          widget.tone == CourierSurfaceTone.shell,
    ),
  );
  Rect key(WidgetTester tester, String label) => tester.getRect(
    find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first,
  );

  group('a window gets the arrangement with the bigger board', () {
    // Level 50 is five by five, with the procedure row, so the tallest console
    // the catalogue has; level 5 is four by four. The side and where the
    // column stands are written out, so a change to the rule is a visible
    // diff and not only a formula.
    const horizontal = <(String, Size, double, double)>[
      // Laptop windows: the board fills the width beside the 640 dp column,
      // less the 12 dp gutter all round, so the group is the window and the
      // column stands at its edge. Unchanged by the cell ceiling.
      ('starter-050', Size(1280, 800), 616, 0), // 331 dp in the column before
      ('starter-005', Size(1280, 800), 616, 0),
      ('starter-050', Size(1366, 768), 702, 0),
      ('starter-005', Size(1366, 768), 702, 0),
      // Large windows: 192 dp a cell at most and 960 dp along the board, and
      // what is left over goes either side of the column and the board
      // together. Before the ceilings these boards were 1056 dp with the
      // column at the window's edge.
      ('starter-050', Size(1920, 1080), 960, 148),
      ('starter-005', Size(1920, 1080), 768, 244),
      ('starter-050', Size(2560, 1440), 960, 468),
      ('starter-005', Size(2560, 1440), 768, 564),
      // Level 29, four by seven: held by the window's width alone it was
      // 1256 dp presented wide at 1920x1080, with the column at the window's
      // edge. Held to 960 dp it is as long either way round and keeps the
      // way it was authored, tall.
      ('starter-014', Size(1920, 1080), 960, (1256 - 960 * 4 / 7) / 2),
      ('starter-014', Size(2560, 1440), 960, (1896 - 960 * 4 / 7) / 2),
    ];

    for (final (id, window, side, columnLeft) in horizontal) {
      testWidgets('${window.width.toInt()}x${window.height.toInt()} stands '
          '$id beside the column', (tester) async {
        final level = catalogue(id);
        await open(tester, level, window: window);

        expect(arrangement(tester), BoardArrangement.horizontal);

        // One width, at the reading side, for all three parts of the column.
        // The hint's panel keeps the 12 dp inset it has on a phone.
        for (final part in [header(tester), console(tester)]) {
          expect(part.left, closeTo(columnLeft, 0.01));
          expect(part.width, courierColumnWidth);
        }
        expect(hint(tester).left, closeTo(columnLeft + 12, 0.01));
        expect(hint(tester).width, courierColumnWidth - 24);
        // The column runs the window's height: the console at its foot.
        expect(header(tester).top, 0);
        expect(console(tester).bottom, window.height);
        // Nothing on the console grew: the keys are a phone's keys.
        expect(key(tester, 'Run').height, 48);

        // Beside it, the size the rule names, one gutter from the column.
        final rect = board(tester);
        const gutter = GameArrangement.boardGutter;
        expect(rect.longestSide, closeTo(side, 0.01));
        expect(
          rect.longestSide / math.max(level.width, level.height),
          lessThanOrEqualTo(192),
        );
        expect(
          rect.left,
          closeTo(columnLeft + courierColumnWidth + gutter, 0.01),
        );
        expect(rect.center.dy, closeTo(window.height / 2, 0.01));
        // Centred as one group: the column, the gutter, the board and the
        // gutter after it, with the same paper either side.
        expect(window.width - (rect.right + gutter), closeTo(columnLeft, 0.01));

        // And the side is the one the rule computed, not an accident of it.
        final best = ScreenLayout.bestBoardIn(
          Size(
            window.width - courierColumnWidth - 2 * gutter,
            window.height - 2 * gutter,
          ),
          columns: level.width,
          rows: level.height,
          ceiling: ScreenLayout.maxCellBeside,
          sideCeiling: ScreenLayout.maxBoardSideBeside,
        );
        expect(rect.width, closeTo(best.size.width, 0.01));
        expect(rect.height, closeTo(best.size.height, 0.01));
        expect(turned(tester), best.turned);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a large window still stands every board shape beside the '
        'column, and so do the laptop windows', (tester) async {
      // The comparison is taken with each arrangement's own ceilings, and the
      // ones beside the column are more than any board in the catalogue can
      // be in the column, so a ceiling cannot hand a desktop window back to
      // the column.
      const gutter = GameArrangement.boardGutter;
      for (final (window, paper) in const [
        (Size(1280, 800), null),
        (Size(1366, 768), null),
        // The least paper either side of the group: 1256 dp beside the
        // column at 1920x1080 and 1896 at 2560x1440, less a 960 dp board.
        (Size(1920, 1080), 148.0),
        (Size(2560, 1440), 468.0),
      ]) {
        for (final id in shapes().values) {
          final level = catalogue(id);
          await open(tester, level, window: window);
          final reason = '$id at $window';
          expect(
            arrangement(tester),
            BoardArrangement.horizontal,
            reason: reason,
          );
          final rect = board(tester);
          expect(
            rect.left,
            greaterThanOrEqualTo(console(tester).right),
            reason: reason,
          );
          final beside = Size(
            window.width - courierColumnWidth - 2 * gutter,
            window.height - 2 * gutter,
          );
          if (paper == null) {
            // A laptop window: the side ceiling cannot reach any board here,
            // so every shape is the size the cell ceiling alone gives it.
            expect(
              beside.longestSide,
              lessThan(ScreenLayout.maxBoardSideBeside),
              reason: reason,
            );
            final cellOnly = ScreenLayout.bestBoardIn(
              beside,
              columns: level.width,
              rows: level.height,
              ceiling: ScreenLayout.maxCellBeside,
            ).size;
            expect(rect.width, closeTo(cellOnly.width, 0.01), reason: reason);
            expect(rect.height, closeTo(cellOnly.height, 0.01), reason: reason);
          } else {
            // A large window: no board shape pins the column to the window's
            // edge. The column stands off it by at least [paper], and the
            // paper after the board's gutter is the same.
            expect(
              rect.longestSide,
              lessThanOrEqualTo(ScreenLayout.maxBoardSideBeside + 0.01),
              reason: reason,
            );
            final column = header(tester);
            expect(
              column.left,
              greaterThanOrEqualTo(paper - 0.01),
              reason: reason,
            );
            expect(
              window.width - (rect.right + gutter),
              closeTo(column.left, 0.01),
              reason: reason,
            );
          }
          expect(tester.takeException(), isNull, reason: reason);
        }
      }
    });

    test('no board in the catalogue is long enough for the side ceiling to '
        'decide an arrangement', () {
      // ScreenLayout.maxBoardSideBeside leaves every arrangement as the cell
      // ceilings alone would decide it only while a board in the column,
      // at 96 dp a cell, is shorter than 960 dp: nine cells at most. A longer
      // board is a change to the rule, and this is where it will show.
      for (final path in LevelCatalog.allPaths) {
        final level = const LevelLoader().decode(
          File(path).readAsStringSync(),
          sourceName: path,
        );
        expect(
          math.max(level.width, level.height) * ScreenLayout.maxCell,
          lessThan(ScreenLayout.maxBoardSideBeside),
          reason: level.id,
        );
      }
    });

    for (final window in const [Size(390, 844), Size(360, 640)]) {
      testWidgets('${window.width.toInt()}x${window.height.toInt()} keeps '
          'the board in the column', (tester) async {
        final level = catalogue('starter-050');
        await open(tester, level, window: window);

        expect(arrangement(tester), BoardArrangement.vertical);
        for (final part in [header(tester), console(tester)]) {
          expect(part.left, 0);
          expect(part.width, window.width);
        }
        expect(hint(tester).left, 12);
        expect(hint(tester).width, window.width - 24);

        // Between the hint and the console, and as big as that box allows.
        final rect = board(tester);
        final top = hint(tester).bottom;
        final bottom = console(tester).top;
        expect(rect.top, greaterThanOrEqualTo(top));
        expect(rect.bottom, lessThanOrEqualTo(bottom + 0.01));
        expect(rect.center.dx, closeTo(window.width / 2, 0.01));
        final box = Size(window.width, bottom - (top + 8));
        final expected = ScreenLayout.boardIn(
          box,
          columns: turned(tester) ? level.height : level.width,
          rows: turned(tester) ? level.width : level.height,
        );
        expect(rect.width, closeTo(expected.width, 0.01));
        expect(rect.height, closeTo(expected.height, 0.01));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the keys are the same size on a phone and on a desktop', (
      tester,
    ) async {
      final level = catalogue('starter-050');
      const labels = ['Forward', 'Left', 'Right', 'Pick / Drop', 'Call P1'];

      await open(tester, level, window: const Size(390, 844));
      expect(arrangement(tester), BoardArrangement.vertical);
      final phone = {for (final l in labels) l: key(tester, l).size};

      await open(tester, level, window: const Size(1280, 800));
      expect(arrangement(tester), BoardArrangement.horizontal);
      for (final l in labels) {
        expect(key(tester, l).size, phone[l], reason: l);
      }
    });
  });

  group(
    'nothing overflows on a small desktop window or a phone on its side',
    () {
      // 844x390 is a phone on its side. Before D-070 the board stayed in the
      // column there and the console overflowed its foot by 6 dp, 18 at 1.3x
      // text; beside the column every board shape fits.
      const phoneOnItsSide = Size(844, 390);
      for (final window in const [
        Size(1024, 600),
        Size(800, 600),
        phoneOnItsSide,
      ]) {
        final name = '${window.width.toInt()}x${window.height.toInt()}';
        testWidgets('$name, every board shape', (tester) async {
          for (final id in shapes().values) {
            final level = catalogue(id);
            await open(tester, level, window: window);
            expect(tester.takeException(), isNull, reason: id);
            if (window == phoneOnItsSide) {
              expect(
                arrangement(tester),
                BoardArrangement.horizontal,
                reason: id,
              );
            }

            final rect = board(tester);
            final screen = Offset.zero & window;
            expect(
              screen.intersect(rect),
              rect,
              reason: '$id board off screen',
            );
            expect(
              screen.intersect(key(tester, 'Run')),
              key(tester, 'Run'),
              reason: '$id: Run is off the screen',
            );
            if (arrangement(tester) == BoardArrangement.horizontal) {
              expect(rect.left, greaterThan(console(tester).right), reason: id);
            } else {
              expect(
                rect.bottom,
                lessThanOrEqualTo(console(tester).top + 0.01),
              );
            }
          }
        });

        testWidgets('$name, the tallest console at 1.3x text', (tester) async {
          await open(
            tester,
            catalogue('starter-050'),
            window: window,
            textScale: 1.3,
          );
          expect(tester.takeException(), isNull);
          expect(find.text('Run'), findsOneWidget);
          final run = key(tester, 'Run');
          expect(
            (Offset.zero & window).intersect(run),
            run,
            reason: 'Run is off the screen',
          );
        });
      }
    },
  );

  group('the arrangement mirrors in right-to-left languages', () {
    const window = Size(1280, 800);
    const gutter = GameArrangement.boardGutter;

    // Left or right of the window, for the column and the board.
    Future<(bool, bool)> sides(
      WidgetTester tester, {
      required Locale locale,
      required bool boardOnLeading,
      Size window = window,
    }) async {
      await open(
        tester,
        catalogue('starter-050'),
        window: window,
        locale: locale,
        boardOnLeading: boardOnLeading,
      );
      expect(arrangement(tester), BoardArrangement.horizontal);
      final column = header(tester);
      expect(console(tester).left, column.left);
      final rect = board(tester);
      final columnOnLeft = column.center.dx < rect.center.dx;
      // Side by side, one gutter apart, whichever way round.
      if (columnOnLeft) {
        expect(rect.left, closeTo(column.right + gutter, 0.01));
      } else {
        expect(rect.right, closeTo(column.left - gutter, 0.01));
      }
      return (columnOnLeft, rect.center.dx < window.width / 2);
    }

    testWidgets('left to right: column first unless the board leads', (
      tester,
    ) async {
      expect(
        await sides(tester, locale: const Locale('en'), boardOnLeading: false),
        (true, false),
      );
      expect(header(tester).left, 0);
      expect(
        await sides(tester, locale: const Locale('en'), boardOnLeading: true),
        (false, true),
      );
      expect(header(tester).right, window.width);
    });

    testWidgets('Urdu: the same, from the right', (tester) async {
      expect(
        await sides(tester, locale: const Locale('ur'), boardOnLeading: false),
        (false, true),
      );
      expect(header(tester).right, window.width);
      // Inside the column the console is mirrored too: the back arrow at the
      // right-hand end of the plaque, the run button at the left of its row.
      final plaque = header(tester);
      expect(
        tester.getCenter(find.byIcon(Icons.arrow_back)).dx,
        greaterThan(plaque.center.dx),
      );
      expect(
        tester.getCenter(find.byIcon(Icons.play_arrow)).dx,
        lessThan(console(tester).center.dx),
      );

      expect(
        await sides(tester, locale: const Locale('ur'), boardOnLeading: true),
        (true, false),
      );
      expect(header(tester).left, 0);
    });

    testWidgets('a large window mirrors the centred group exactly', (
      tester,
    ) async {
      // At 1920x1080 the board is capped and the column and the board are
      // centred together, so the mirror is a statement about both margins,
      // not only about which side each part is on.
      const large = Size(1920, 1080);
      Rect mirrored(Rect r) => Rect.fromLTRB(
        large.width - r.right,
        r.top,
        large.width - r.left,
        r.bottom,
      );

      for (final leading in [false, true]) {
        await sides(
          tester,
          locale: const Locale('en'),
          boardOnLeading: leading,
          window: large,
        );
        final column = header(tester);
        final rect = board(tester);
        expect(rect.size, const Size(960, 960));
        // The paper either side of the group is the same, less the gutter
        // that belongs to the board's far side.
        final outerLeft = math.min(column.left, rect.left - gutter);
        final outerRight =
            large.width - math.max(column.right, rect.right + gutter);
        expect(
          outerLeft,
          closeTo(outerRight, 0.01),
          reason: 'leading $leading',
        );
        expect(outerLeft, closeTo(148, 0.01), reason: 'leading $leading');

        await sides(
          tester,
          locale: const Locale('ur'),
          boardOnLeading: leading,
          window: large,
        );
        expect(header(tester), mirrored(column), reason: 'leading $leading');
        expect(console(tester).left, header(tester).left);
        expect(board(tester), mirrored(rect), reason: 'leading $leading');
        expect(tester.takeException(), isNull);
      }
    });
  });

  testWidgets('the coach arrow stays on the live key beside the board', (
    tester,
  ) async {
    // The guided first level (D-066), in a desktop tab.
    final level = catalogue('starter-001');
    expect(level.demo, isNotEmpty);
    await open(tester, level, window: const Size(1280, 800), showDemo: true);
    expect(arrangement(tester), BoardArrangement.horizontal);
    final text = courierText(tester.element(find.byType(GameScreen)));

    final pointing = find.byWidgetPredicate(
      (widget) => widget is CoachArrow && widget.pointing,
    );

    void expectArrowOver(String label) {
      expect(pointing, findsOneWidget, reason: 'one arrow, over $label');
      expect(
        find.descendant(of: pointing, matching: find.text(label)),
        findsOneWidget,
        reason: 'the arrow is not on $label',
      );
      // The key's own box: the arrow hangs from the top of it.
      final target = tester.getRect(pointing);
      expect(key(tester, label).center.dx, closeTo(target.center.dx, 0.5));
      final arrow = tester.getRect(
        find.descendant(
          of: pointing,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is CustomPaint &&
                widget.painter.runtimeType.toString() == '_ArrowPainter',
          ),
        ),
      );
      // Drawn centred over the key, in the column and nowhere near the board.
      expect(arrow.center.dx, closeTo(target.center.dx, 0.5));
      // At rest 6 dp above the key; the bounce reaches 2 dp into it.
      expect(arrow.bottom, lessThanOrEqualTo(target.top + 2.5));
      expect(arrow.bottom, greaterThanOrEqualTo(target.top - 6.5));
      expect(arrow.right, lessThanOrEqualTo(header(tester).right));
      expect(arrow.overlaps(board(tester)), isFalse);
    }

    for (final (step, command) in level.demo.indexed) {
      final label = text.command(command);
      expectArrowOver(label);
      await tester.tap(find.text(label).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('${step + 1}/${level.instructionLimit}'), findsWidgets);
    }
    expectArrowOver('Run');
    expect(arrangement(tester), BoardArrangement.horizontal);

    // Let the run finish so no timer outlives the test.
    await tester.tap(find.text('Run'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
  });

  for (final (window, expected) in const [
    (Size(1280, 800), BoardArrangement.horizontal),
    (Size(390, 844), BoardArrangement.vertical),
  ]) {
    testWidgets('every control answers, ${expected.name}', (tester) async {
      // The render object lays out and hit-tests the column itself, so each part
      // of it is pressed here rather than assumed -- through a delivery, whose
      // panel once took every dp it was offered and left the board none.
      final level = catalogue('starter-005');
      var nexts = 0;
      tester.view.physicalSize = window;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          theme: CourierTheme.build(),
          builder: CourierTheme.surface(),
          home: GameScreen(
            level: level,
            levelNumber: 5,
            levelCount: 50,
            onCompleted: (_) async {},
            onNext: () => nexts++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(arrangement(tester), expected);
      final placed = board(tester);
      final run = key(tester, 'Run');

      // The hint opens and folds.
      await tester.tap(find.text('Hint'));
      await tester.pumpAndSettle();
      expect(find.text('Hint'), findsNothing);
      await tester.tap(find.byIcon(Icons.expand_less));
      await tester.pumpAndSettle();
      expect(find.text('Hint'), findsOneWidget);

      // A program into the wall, stepped forward and back.
      for (final label in ['Left', 'Forward', 'Pick / Drop', 'Right']) {
        await tester.tap(find.text(label).last);
        await tester.pump();
      }
      await tester.tap(find.text('Forward').last);
      await tester.pumpAndSettle();
      expect(find.text('5/10'), findsOneWidget);
      await tester.tap(find.byTooltip('Step forward one instruction'));
      await tester.pumpAndSettle();
      expect(find.text('1/5'), findsOneWidget);
      await tester.tap(find.byTooltip('Step back one instruction'));
      await tester.pumpAndSettle();
      expect(find.text('0/5'), findsOneWidget);

      // The speed key turns over.
      final speed = find.textContaining('×');
      final before = tester.widget<Text>(speed).data;
      await tester.tap(speed);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(speed).data, isNot(before));

      // Run, stop part-way, resume, and the failure is named.
      await tester.tap(find.text('Run'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Stop'));
      await tester.pumpAndSettle();
      expect(find.text('Resume'), findsOneWidget);
      await tester.tap(find.text('Resume'));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(
        find.text('Blocked: a wall or the board edge is ahead.'),
        findsOneWidget,
      );

      // Cleared, then delivered: the completion panel takes the hint's place
      // and Next goes on.
      await tester.tap(find.byTooltip('Clear Main'));
      await tester.pumpAndSettle();
      for (final label in [
        'Left',
        'Forward',
        'Pick / Drop',
        'Forward',
        'Forward',
        'Right',
        'Forward',
        'Forward',
        'Forward',
        'Pick / Drop',
      ]) {
        await tester.tap(find.text(label).last);
        await tester.pump();
      }
      await tester.tap(find.text('Run'));
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      expect(find.text('Delivery complete'), findsOneWidget);
      // The console's foot stays where it was: Next is on Run's row. (Its
      // left edge follows the step counter beside it, which grew.)
      expect(console(tester).bottom, window.height);
      expect(key(tester, 'Next').top, run.top);
      expect(key(tester, 'Next').bottom, run.bottom);
      if (expected == BoardArrangement.horizontal) {
        expect(board(tester), placed, reason: 'the board moved');
      } else {
        // In the column the board gives way to the panel above it, as it always
        // has, but it keeps a real size and its place between the two.
        expect(
          board(tester).shortestSide,
          greaterThan(placed.shortestSide / 2),
        );
        expect(board(tester).center.dx, closeTo(placed.center.dx, 0.01));
      }
      await tester.tap(find.text('Next'));
      await tester.pump();
      expect(nexts, 1);

      expect(arrangement(tester), expected);
      expect(tester.takeException(), isNull);
    });
  }

  group('the arrangement holds while the level is played', () {
    // 900x720, with this level's hint folded, is just on the column's side of
    // the line: the column leaves the board a 342.7 dp side against 314.7
    // beside it. Opening the four-line hint takes 75 dp from the column, and
    // measured afresh that would put the board beside it.
    const window = Size(900, 720);
    LevelDefinition level({
      int width = 4,
      int height = 3,
      bool pinned = false,
    }) => LevelDefinition(
      schemaVersion: 2,
      id: 'arrangement-hold-${width}x$height${pinned ? '-pinned' : ''}',
      packId: 'test',
      title: 'Hold',
      instruction:
          'A long line that wraps over several lines when it is opened, so '
          'that opening it takes a good deal more height than the folded hint '
          'does, which is the point of it here and nothing else at all.',
      instructionPinned: pinned,
      width: width,
      height: height,
      robotStart: const GridPosition(0, 1),
      robotDirection: Direction.east,
      parcelPosition: const GridPosition(1, 1),
      dockPosition: const GridPosition(2, 1),
      walls: const {},
      allowedCommands: const {
        RobotCommand.forward,
        RobotCommand.left,
        RobotCommand.right,
        RobotCommand.action,
      },
      instructionLimit: 6,
      procedureSlots: 0,
      parCommands: 4,
    );

    testWidgets('the hint is what is at stake in this window', (tester) async {
      // The same level with its line pinned open from the start: the column
      // as it opens is taller, and the board stands beside it. Without this
      // the test below could pass in a window nowhere near the line.
      await open(tester, level(pinned: true), window: window);
      expect(arrangement(tester), BoardArrangement.horizontal);
    });

    testWidgets('opening the hint does not move the board out of the column', (
      tester,
    ) async {
      final folding = level();
      await open(tester, folding, window: window);
      expect(arrangement(tester), BoardArrangement.vertical);
      final folded = board(tester);

      await tester.tap(find.text('Hint'));
      await tester.pumpAndSettle();
      expect(find.textContaining('A long line'), findsOneWidget);
      expect(arrangement(tester), BoardArrangement.vertical);
      expect(board(tester).center.dx, closeTo(folded.center.dx, 0.01));
      expect(
        board(tester).height,
        lessThan(folded.height),
        reason: 'the test needs a hint that takes height from the board',
      );

      // A run's status and a failure's do not move it either.
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Forward').last);
        await tester.pump();
      }
      await tester.tap(find.text('Run'));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.text('Run again'), findsOneWidget);
      expect(arrangement(tester), BoardArrangement.vertical);

      // A new window size is a new decision, and it is taken on the column as
      // the level opened, not as it is now: one dp taller with the hint open
      // stands where opening that window afresh stands, so how a window was
      // reached cannot change the answer.
      final taller = window + const Offset(0, 1);
      tester.view.physicalSize = taller;
      await tester.pumpAndSettle();
      expect(arrangement(tester), BoardArrangement.vertical);
      expect(tester.takeException(), isNull);

      await open(tester, folding, window: taller);
      expect(arrangement(tester), BoardArrangement.vertical);
    });

    testWidgets('a resize that leaves the board its box does not turn it '
        'at the next key', (tester) async {
      // Three by six in a tall, narrow desktop window: the column is at its
      // full width and the board stands in it upright. Widening the window by
      // 10 dp changes nothing the board is handed. The turn it was drawn with
      // once lagged behind the one decided, and the next key press turned the
      // board mid-level (D-051).
      final tall = level(width: 3, height: 6);
      await open(tester, tall, window: const Size(700, 1040));
      expect(arrangement(tester), BoardArrangement.vertical);
      expect(turned(tester), isFalse);

      await tester.tap(find.text('Hint'));
      await tester.pumpAndSettle();
      final opened = board(tester);
      expect(opened.height, greaterThan(opened.width));

      tester.view.physicalSize = const Size(710, 1040);
      await tester.pumpAndSettle();
      expect(turned(tester), isFalse);
      expect(board(tester).size, opened.size);

      await tester.tap(find.text('Forward').last);
      await tester.pumpAndSettle();
      expect(turned(tester), isFalse);
      // The first command shortens the status line, so the board may grow;
      // it may not turn, or leave the middle of the window.
      final after = board(tester);
      expect(after.height, greaterThan(after.width));
      expect(after.center.dx, closeTo(355, 0.01));
      expect(tester.takeException(), isNull);
    });
  });
}
