import 'dart:io';
import 'dart:ui' as ui;
import 'dart:ui' show BoxHeightStyle;

import 'package:courier_bot/game/application/game_session.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/board_view.dart';
import 'package:courier_bot/game/presentation/game_arrangement.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/game/presentation/program_strip.dart';
import 'package:courier_bot/game/presentation/screen_layout.dart';
import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:courier_bot/l10n/labels.dart';
import 'package:courier_bot/l10n/level_text.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:courier_bot/theme/courier_colors.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:courier_bot/theme/material_surface.dart';
import 'package:courier_bot/theme/script_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Urdu is set at the line height nastaliq asks for wherever one line of it
/// stands over another, and nothing else moves.
///
/// Nastaliq hangs and climbs: its face asks for 2.5 em a line. Material sets
/// its styles at 1.33 to 1.5 and the game's instruction at 1.35, and held to
/// those the lines of a wrapped instruction ran through each other, a level's
/// name stood over the top of its plaque and "مرکزی" touched the top of its
/// row. The theme now hands every style's line height to the face for an Urdu
/// reader, and to nobody else.
///
/// A label that stands on one line has no line to run into, and the face's
/// height cost a phone's board a third of its cells. So the console's labels
/// and the plaque's count are held to the least line their strokes need in
/// what holds them, measured, and go back to the face's the moment they wrap.
void main() {
  setUpAll(() async {
    // The real face: the test font has no metrics worth measuring, and what
    // went wrong was this face's.
    TestWidgetsFlutterBinding.ensureInitialized();
    final loader = FontLoader('Noto Nastaliq Urdu');
    for (final weight in ['400', '700']) {
      final bytes = File(
        'assets/fonts/NotoNastaliqUrdu-$weight.ttf',
      ).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
    // And the real Latin face, which the layout tests below need as much. The
    // nastaliq files carry the digits and a few Latin letters, so without
    // Roboto "P1", "0/9" and the slot numbers fell back to nastaliq and were
    // set 2.5 em a line, and the console measured 35 dp taller than a phone
    // draws it. Roboto ships with the SDK the tests run on, where
    // tool/preview_shots.dart finds it; unstyled text is set in it too.
    final fonts = Directory(
      '${File(Platform.resolvedExecutable).parent.parent.parent.parent.path}'
      '/artifacts/material_fonts',
    );
    for (final family in ['Roboto', 'FlutterTest']) {
      final roboto = FontLoader(family);
      for (final file in [
        'Roboto-Regular.ttf',
        'Roboto-Medium.ttf',
        'Roboto-Bold.ttf',
      ]) {
        final bytes = File('${fonts.path}/$file').readAsBytesSync();
        roboto.addFont(Future.value(ByteData.sublistView(bytes)));
      }
      await roboto.load();
    }
  });

  const urdu = Locale('ur');
  const english = Locale('en');
  const arabic = Locale('ar');
  const hindi = Locale('hi');

  List<TextStyle?> stylesOf(TextTheme theme) => [
    theme.displayLarge,
    theme.displayMedium,
    theme.displaySmall,
    theme.headlineLarge,
    theme.headlineMedium,
    theme.headlineSmall,
    theme.titleLarge,
    theme.titleMedium,
    theme.titleSmall,
    theme.bodyLarge,
    theme.bodyMedium,
    theme.bodySmall,
    theme.labelLarge,
    theme.labelMedium,
    theme.labelSmall,
  ];

  test('an Urdu reader gets every style with its line height left to the '
      'face', () {
    expect(
      ScriptFonts.setsOwnLineHeight(ScriptFonts.familyForLanguage('ur')),
      isTrue,
    );
    final themed = CourierTheme.forLocale(CourierTheme.build(), urdu);
    for (final style in stylesOf(themed.textTheme)) {
      expect(style!.height, kTextHeightNone, reason: '${style.debugLabel}');
      expect(CourierTheme.linesFromFace(style), isTrue);
    }
  });

  test('every other reader gets exactly the theme they had', () {
    final base = CourierTheme.build();
    for (final locale in AppLocalizations.supportedLocales) {
      if (locale.languageCode == 'ur') {
        continue;
      }
      final themed = CourierTheme.forLocale(base, locale);
      expect(
        themed.textTheme,
        base.textTheme.apply(
          fontFamilyFallback: CourierTheme.scriptFallbacks(locale),
        ),
        reason: locale.languageCode,
      );
      final before = stylesOf(base.textTheme);
      final after = stylesOf(themed.textTheme);
      for (var i = 0; i < before.length; i++) {
        expect(after[i]!.height, before[i]!.height);
        expect(after[i]!.height, isNot(kTextHeightNone));
      }
    }
  });

  test('a spacing a screen sets for itself gives way only to the face', () {
    const material = TextStyle(fontSize: 14, height: 1.43);
    expect(CourierTheme.lineHeight(material, 1.35)!.height, 1.35);
    const face = TextStyle(fontSize: 14, height: kTextHeightNone);
    expect(CourierTheme.lineHeight(face, 1.35)!.height, kTextHeightNone);
    expect(CourierTheme.lineHeight(null, 1.35), isNull);
  });

  /// Level 10: a procedure, so the MAIN row is named, and an instruction that
  /// wraps on a phone in both languages.
  final level = _bundled('starter-010');

  Future<AppLocalizations> pumpLevel(WidgetTester tester, Locale locale) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        // As the app does it (lib/app/app.dart).
        builder: CourierTheme.surface(
          (context, child) => Theme(
            data: CourierTheme.forLocale(Theme.of(context), locale),
            child: child!,
          ),
        ),
        home: GameScreen(
          level: level,
          levelNumber: 10,
          levelCount: 50,
          onCompleted: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final text = lookupAppLocalizations(locale);
    await tester.tap(find.text(text.hint));
    await tester.pumpAndSettle();
    return text;
  }

  /// A status bar and a gesture bar, in dp: what a phone keeps for itself out
  /// of the window the app is handed.
  ///
  /// Every other window in this file is measured at zero insets, which no
  /// phone has. 48 and 24 are an ordinary Android pair -- a 24 dp status bar
  /// under a 48 dp cutout is more, a button-navigation phone is less -- and
  /// they are here so the rows that turn on a threshold are measured once with
  /// a phone's own furniture in the way, rather than only in a window nobody
  /// holds.
  const deviceInsets = (top: 48.0, bottom: 24.0);

  /// Level [id] as the app builds it, on a phone of [size], with its hint as
  /// the level opens it or, with [openHint], open.
  ///
  /// [insets] is what the system takes off the window, the same figures
  /// `MediaQuery.padding` would carry on a device; the default is none, which
  /// is what the rest of this file measures in.
  ///
  /// [level] replaces the level the id names, for a board or an instruction no
  /// bundled level has.
  Future<LevelDefinition> pumpPhone(
    WidgetTester tester,
    String id, {
    Size size = const Size(360, 640),
    Locale locale = urdu,
    double textScale = 1,
    bool openHint = false,
    bool boldText = false,
    ({double top, double bottom})? insets,
    LevelDefinition? level,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    if (insets != null) {
      tester.view.padding = FakeViewPadding(
        top: insets.top * 3,
        bottom: insets.bottom * 3,
      );
    }
    addTearDown(tester.view.reset);
    level ??= _bundled(id);
    final number =
        LevelCatalog.allPaths.indexWhere((path) => path.endsWith('/$id.json')) +
        1;
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(
          (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              boldText: boldText,
            ),
            child: Theme(
              data: CourierTheme.forLocale(Theme.of(context), locale),
              child: child!,
            ),
          ),
        ),
        home: GameScreen(
          // A fresh screen per level, so nothing it measured or decided for
          // the last one carries over.
          key: ValueKey('$id $size $locale $textScale $openHint $boldText'),
          level: level,
          levelNumber: number,
          levelCount: LevelCatalog.allPaths.length,
          onCompleted: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final hint = find.text(lookupAppLocalizations(locale).hint);
    if (openHint && hint.evaluate().isNotEmpty) {
      await tester.tap(hint);
      await tester.pumpAndSettle();
    }
    return level;
  }

  /// The tops of [paragraph]'s lines, in order, as the line boxes lay them.
  List<double> lineTops(RenderParagraph paragraph) {
    final length = paragraph.text.toPlainText().length;
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: length),
      boxHeightStyle: BoxHeightStyle.max,
    );
    return {for (final box in boxes) (box.top * 100).round() / 100}.toList()
      ..sort();
  }

  /// The board's cell, in dp: the same figure the board floors below, the
  /// tables in `docs/VISUAL_DESIGN.md` and `board_fits_test` are measured in.
  double cellOf(WidgetTester tester, LevelDefinition level) {
    final board = tester.getSize(find.byType(BoardView));
    final turned = tester.widget<BoardView>(find.byType(BoardView)).turned;
    return turned ? board.width / level.height : board.height / level.height;
  }

  /// The instruction band: the hint's own padding in the column, which is the
  /// only place in `lib/` that padding is used, so it is how the band is found.
  final band = find.byWidgetPredicate(
    (widget) =>
        widget is Padding &&
        widget.padding == const EdgeInsets.fromLTRB(12, 0, 12, 8),
  );

  /// The band's height, panel and the 8 dp under it: the figure the board's
  /// floor buys back out of.
  double bandHeight(WidgetTester tester) => tester.getSize(band).height;

  /// The arrangement's children, in the order it lays them out: 0 the header,
  /// 1 the instruction band, 2 the board, 3 the console.
  RenderBox nth(WidgetTester tester, int index) {
    final render = tester.renderObject<RenderGameArrangement>(
      find.byType(GameArrangement),
    );
    var child = render.firstChild!;
    for (var i = 0; i < index; i++) {
      child = render.childAfter(child)!;
    }
    return child;
  }

  /// Where the arrangement put [child] down the window.
  double topOf(RenderBox child) =>
      (child.parentData! as BoxParentData).offset.dy;

  /// How far the console reaches up over the instruction band, in dp. Zero
  /// where they meet, which is what the column is meant to look like.
  ///
  /// The console is pinned to the foot of the window, so a console given more
  /// room than there is under the band does not scroll or clip -- it grows
  /// upward and paints over the band.
  double consoleOverBand(WidgetTester tester) {
    final hint = nth(tester, 1);
    final console = nth(tester, 3);
    return topOf(hint) + hint.size.height - topOf(console);
  }

  BoardArrangement arrangementOf(WidgetTester tester) => tester
      .renderObject<RenderGameArrangement>(find.byType(GameArrangement))
      .arrangement;

  /// The box of every focus ring actually being drawn (D-069). The same read
  /// as `play_by_keyboard_test`'s.
  List<Rect> litRings(WidgetTester tester) {
    final accent = CourierColors.standard.accent;
    return [
      for (final element
          in find
              .byWidgetPredicate(
                (widget) =>
                    widget is CustomPaint &&
                    widget.foregroundPainter.runtimeType.toString() ==
                        '_FocusRingPainter',
              )
              .evaluate())
        if (element.renderObject! case final RenderBox box
            when box.attached && box.hasSize && _paintsRing(element, accent))
          box.localToGlobal(Offset.zero) & box.size,
    ];
  }

  /// Whether the band carries a chevron -- the affordance that says a manual
  /// can be opened or shut.
  bool bandHasChevron(WidgetTester tester) => find
      .descendant(
        of: band,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Icon &&
              (widget.icon == Icons.chevron_right ||
                  widget.icon == Icons.expand_less),
        ),
      )
      .evaluate()
      .isNotEmpty;

  testWidgets('a wrapped Urdu instruction has its lines at least 2 em apart', (
    tester,
  ) async {
    final text = await pumpLevel(tester, urdu);
    final instruction = localisedLevelLine(text, level.id)!;
    final paragraph = tester.renderObject<RenderParagraph>(
      find.text(instruction),
    );
    final size = paragraph.text.style!.fontSize!;
    final tops = lineTops(paragraph);

    expect(tops.length, greaterThan(1), reason: 'It has to wrap to be tested.');
    for (var i = 1; i < tops.length; i++) {
      expect(
        tops[i] - tops[i - 1],
        greaterThanOrEqualTo(2 * size),
        reason:
            'Held to 1.35, line ${i + 1} ran up through line $i. The face asks '
            'for 2.5 em.',
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('in English the instruction keeps its 1.35', (tester) async {
    await pumpLevel(tester, english);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.text(level.instruction),
    );
    final size = paragraph.text.style!.fontSize!;
    final tops = lineTops(paragraph);

    expect(tops.length, greaterThan(1), reason: 'It has to wrap to be tested.');
    for (var i = 1; i < tops.length; i++) {
      // Within half a pixel: the engine rounds each line to a whole one, so
      // 18.9 is laid out as 19.
      expect(tops[i] - tops[i - 1], closeTo(1.35 * size, 0.5));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('a paragraph of Urdu on the level screen stands on one line or '
      'has its lines a nastaliq line apart, and the plaque holds the title', (
    tester,
  ) async {
    final text = await pumpLevel(tester, urdu);

    // Every paragraph with Urdu in it: the title and the count on the plaque,
    // the instruction, the status line, "مرکزی" on its row, the note under P1
    // and the command keys.
    final urduScript = RegExp(r'[\u0600-\u06FF]');
    var wrapped = 0;
    var held = 0;
    for (final element in find.byType(RichText).evaluate()) {
      final paragraph = element.renderObject! as RenderParagraph;
      final words = paragraph.text.toPlainText();
      if (!urduScript.hasMatch(words)) {
        continue;
      }
      final size = paragraph.textScaler.scale(paragraph.text.style!.fontSize!);
      final lines = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: words.length),
        boxHeightStyle: BoxHeightStyle.max,
      );
      final tops = {for (final line in lines) line.top.round()};
      if (tops.length == 1) {
        if (paragraph.strutStyle != null) {
          held += 1;
        }
        continue;
      }
      expect(
        paragraph.strutStyle,
        isNull,
        reason: '"$words" wraps, and is still held to one line\'s height',
      );
      for (final line in lines) {
        expect(
          line.bottom - line.top,
          greaterThanOrEqualTo(2 * size),
          reason: '"$words" is set shorter than nastaliq needs',
        );
      }
      wrapped += 1;
    }
    expect(wrapped, greaterThanOrEqualTo(1), reason: 'the instruction');
    // The count, the status line, "مرکزی", the note under P1, four keys.
    expect(held, greaterThanOrEqualTo(8));

    // The bar is as tall as its two lines need, and they sit inside the
    // plaque's rim rather than over the top of it or under its foot.
    final bar = tester.getRect(find.byType(AppBar));
    expect(bar.height, greaterThan(68));
    final plaque = tester.getRect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(CourierMaterialSurface),
      ),
    );
    final title = tester.getRect(
      find.text(localisedLevelTitle(text, level.id)!),
    );
    final count = tester.getRect(find.text(text.levelOfCount(10, 50)));
    expect(title.top, greaterThanOrEqualTo(plaque.top + 3));
    expect(count.top, greaterThanOrEqualTo(title.bottom));
    expect(count.bottom, lessThanOrEqualTo(plaque.bottom - 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('in English no line on the level screen is held to a strut, and '
      'the console is not told it grew', (tester) async {
    await pumpLevel(tester, english);
    for (final element in find.byType(RichText).evaluate()) {
      final paragraph = element.renderObject! as RenderParagraph;
      expect(
        paragraph.strutStyle,
        isNull,
        reason: paragraph.text.toPlainText(),
      );
    }
    final arrangement = tester.widget<GameArrangement>(
      find.byType(GameArrangement),
    );
    expect(arrangement.consoleGrowth, 0);
    expect(arrangement.boardKeeps, 0);
  });

  testWidgets('in English the bar is still 68', (tester) async {
    await pumpLevel(tester, english);
    expect(tester.getSize(find.byType(AppBar)).height, 68);
  });

  testWidgets(
    'the hint\'s bulb and chevron sit level with a nastaliq line, and '
    'stay at the top of an English one',
    (tester) async {
      for (final locale in [urdu, english]) {
        await pumpPhone(tester, 'starter-010', locale: locale);
        final text = lookupAppLocalizations(locale);
        final word = tester.getRect(find.text(text.hint));
        final bulb = tester.getRect(find.byIcon(Icons.lightbulb_outline));
        // The hint's own, not the one on the step key in the run row.
        final chevron = tester.getRect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Icon &&
                widget.icon == Icons.chevron_right &&
                widget.size == 20,
          ),
        );
        if (locale == urdu) {
          // Held to the top of a 35 dp line, both stood ten dp above the word.
          expect(bulb.center.dy, closeTo(word.center.dy, 0.5));
          expect(chevron.center.dy, closeTo(word.center.dy, 0.5));
        } else {
          expect(bulb.top, word.top);
          expect(chevron.top, word.top);
        }
      }
    },
  );

  group('on a phone, in Urdu', () {
    /// The first row of the command pad, against the part of the console that
    /// scrolls: how far its key [label] stands inside the view, and its key.
    ({Rect view, Rect label, Rect key}) firstKey(
      WidgetTester tester,
      AppLocalizations text,
    ) {
      final label = find.text(text.commandForward).first;
      return (
        view: tester.getRect(
          find.ancestor(of: label, matching: find.byType(Scrollable)).first,
        ),
        label: tester.getRect(label),
        key: tester.getRect(
          find
              .ancestor(of: label, matching: find.byType(CourierPressSurface))
              .first,
        ),
      );
    }

    /// Taps Forward until [section] reports itself full, then puts the pad
    /// back where it rests -- otherwise what is measured is how far tapping
    /// scrolled it and not the layout.
    Future<void> fill(WidgetTester tester, AppLocalizations text) async {
      final full = find.text(text.sectionFull(text.sectionMain));
      for (var i = 0; i < 24 && full.evaluate().isEmpty; i++) {
        await tester.tap(
          find.text(text.commandForward).first,
          warnIfMissed: false,
        );
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(full, findsOneWidget, reason: 'MAIN did not fill');
      final position = tester
          .state<ScrollableState>(
            find
                .ancestor(
                  of: find.text(text.commandForward).first,
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      if (position.pixels != 0) {
        position.jumpTo(0);
        await tester.pumpAndSettle();
      }
    }

    testWidgets('the first row of keys shows on a 360x640 phone as it does in '
        'English', (tester) async {
      // The taller bar used to come out of the console's cap, and on levels 7
      // and 10 the keys' names stood half under the run row. On levels 29 and
      // 50 -- a MAIN of two rows, P1 and its note above the keys -- the
      // console's taller lines as well put the whole row under it, names and
      // all. English shows these two with their names in view and the foot
      // of the keys under the run row; so does Urdu now, to the dp.
      for (final id in [
        'starter-007',
        'starter-010',
        'starter-014',
        'starter-050',
      ]) {
        final rows = <Locale, ({Rect view, Rect label, Rect key})>{};
        for (final locale in [urdu, english]) {
          await pumpPhone(tester, id, locale: locale);
          rows[locale] = firstKey(tester, lookupAppLocalizations(locale));
          expect(tester.takeException(), isNull);
        }
        final row = rows[urdu]!;
        final plain = rows[english]!;
        expect(row.label.top, greaterThanOrEqualTo(row.view.top), reason: id);
        expect(
          row.label.bottom,
          lessThanOrEqualTo(row.view.bottom),
          reason: id,
        );
        expect(
          row.key.bottom - row.view.bottom,
          lessThanOrEqualTo(plain.key.bottom - plain.view.bottom + 0.5),
          reason: '$id: less of the key shows than in English',
        );
      }
    });

    testWidgets('every status sentence a player can reach stands on one line', (
      tester,
    ) async {
      // [GameArrangement.consoleGrowth] is measured from a status line of one
      // line and has no width to check that against, so what keeps it true is
      // the translations (D-073). A sentence that wraps takes the face's
      // height instead, and the pinned status grows 43 dp into the part of the
      // console that scrolls -- which is what the test below holds at zero.
      //
      // The budget is the slot the sentence is drawn in, read off the live
      // paragraph rather than computed here. The status row's `full` branch
      // carries the 20 dp rail icon where every other state carries an 18 dp
      // one, so its sentence is drawn in 2 dp less.
      //
      // `demonstrating` is left out: `playDemo` has no caller under `lib/`
      // -- `showDemo` only sets the coaching flag (D-066) -- so a player
      // cannot reach that sentence. It does not fit, and does not have to.
      final text = lookupAppLocalizations(urdu);
      for (final size in [const Size(360, 640), const Size(390, 844)]) {
        await pumpPhone(tester, 'starter-010', size: size);
        final live = tester.renderObject<RenderParagraph>(
          find.text(text.status(SessionStatus.empty)).first,
        );
        expect(
          live.strutStyle,
          isNotNull,
          reason: 'the status line is held to one line at the normal size',
        );
        final slot = live.constraints.maxWidth;
        final budgeted = <(String, String, double)>[
          for (final value in SessionStatus.values)
            if (value != SessionStatus.demonstrating)
              (value.name, text.status(value, step: 3, total: 9), slot),
          ('sectionFull(MAIN)', text.sectionFull(text.sectionMain), slot - 2),
          (
            'sectionFull(P1)',
            text.sectionFull(text.sectionProcedure1),
            slot - 2,
          ),
        ];
        final over = <String>[];
        var tightest = double.infinity;
        var tightestName = '';
        for (final (name, words, budget) in budgeted) {
          final span = TextSpan(text: words, style: live.text.style);
          final held = TextPainter(
            text: span,
            textDirection: live.textDirection,
            textScaler: live.textScaler,
            locale: live.locale,
            strutStyle: live.strutStyle,
            maxLines: 1,
          )..layout(maxWidth: budget);
          final wraps = held.didExceedMaxLines;
          held.dispose();
          final natural = TextPainter(
            text: span,
            textDirection: live.textDirection,
            textScaler: live.textScaler,
            locale: live.locale,
            strutStyle: live.strutStyle,
            maxLines: 1,
          )..layout();
          final margin = budget - natural.width;
          natural.dispose();
          if (margin < tightest) {
            tightest = margin;
            tightestName = name;
          }
          if (wraps) {
            over.add(
              '$name: ${(-margin).toStringAsFixed(1)} dp over a '
              '${budget.toStringAsFixed(1)} dp slot',
            );
          }
        }
        expect(
          over,
          isEmpty,
          reason:
              'On a ${size.width.round()} dp column these wrap, so the pinned '
              'status grows and the pad drops with it. Shorten them in '
              'tool/l10n/translations/ur.py, or take the reversal trigger in '
              'D-073 and give the console a ceiling:\n${over.join('\n')}',
        );
        expect(
          tightest,
          greaterThan(0),
          reason:
              'tightest: $tightestName, ${tightest.toStringAsFixed(1)} dp '
              'on a ${size.width.round()} dp column',
        );
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('filling MAIN moves neither the keys nor the board, in either '
        'language', (tester) async {
      // The sentence that says MAIN is full used to take two nastaliq lines on
      // a 360 dp phone where English kept it on one, so the pinned status grew
      // 43 dp. Where the console is at its cap (360x640) that came off the
      // scrolling part and the key names went 36.7 dp under the run row; where
      // it is under its cap (360x800, a common Android size) the console grew
      // instead and the board shrank mid-play, level 50's cells going 39.0 to
      // 30.4 while the player was editing. Both are gone: the state that moved
      // the pad was removed rather than paid for (D-073).
      for (final size in [const Size(360, 640), const Size(360, 800)]) {
        for (final id in ['starter-014', 'starter-050']) {
          for (final locale in [urdu, english]) {
            final level = await pumpPhone(
              tester,
              id,
              size: size,
              locale: locale,
            );
            final text = lookupAppLocalizations(locale);
            final where = '$id in ${locale.languageCode} on $size';
            final before = firstKey(tester, text);
            final cellBefore = cellOf(tester, level);
            expect(
              before.label.bottom,
              lessThanOrEqualTo(before.view.bottom),
              reason: '$where: the name starts in view',
            );

            await fill(tester, text);

            final after = firstKey(tester, text);
            expect(
              after.key.bottom - after.view.bottom,
              closeTo(before.key.bottom - before.view.bottom, 0.5),
              reason: '$where: the first row of keys moved',
            );
            expect(
              after.label.bottom,
              lessThanOrEqualTo(after.view.bottom),
              reason: '$where: the key name left the view',
            );
            expect(
              cellOf(tester, level),
              closeTo(cellBefore, 0.5),
              reason: '$where: the board changed size under the player',
            );
            // The reason all of the above holds: the sentence stands on one
            // line, so in Urdu it is still held to the status line's own
            // strut, which is the height the console's growth was measured
            // from. English has no strut here and never did.
            final status = tester.renderObject<RenderParagraph>(
              find.text(text.sectionFull(text.sectionMain)).first,
            );
            expect(
              lineTops(status).length,
              1,
              reason: '$where: the full-MAIN sentence wrapped',
            );
            expect(
              status.strutStyle,
              locale == urdu ? isNotNull : isNull,
              reason: '$where: the strut under the full-MAIN sentence',
            );
            expect(tester.takeException(), isNull);
          }
        }
      }
    });

    testWidgets('a status sentence that wraps is set a nastaliq line apart', (
      tester,
    ) async {
      // No reachable sentence wraps at the normal text size any more, so the
      // fallback is tested where it still fires: the level as it opens, at
      // 130% text on a 360 dp phone, where the status is two lines in Urdu and
      // in English both. Held to the status line's one-line height, its second
      // line would run up into its first.
      await pumpPhone(tester, 'starter-010', textScale: 1.3);
      final text = lookupAppLocalizations(urdu);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text(text.status(SessionStatus.empty)).first,
      );
      final size = paragraph.textScaler.scale(paragraph.text.style!.fontSize!);
      final tops = lineTops(paragraph);
      expect(tops.length, 2, reason: 'It has to wrap to be tested.');
      expect(paragraph.strutStyle, isNull);
      expect(tops[1] - tops[0], greaterThanOrEqualTo(2 * size));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a label held to one line keeps its strokes clear of what holds '
        'it, at 100% and 130% text', (tester) async {
      final text = lookupAppLocalizations(urdu);
      // Wide enough that every status sentence stands on one line, so each is
      // measured at the status line's one-line height. The room above and
      // below a line does not depend on the window's width.
      const window = Size(640, 1400);
      for (final scale in [1.0, 1.3]) {
        await pumpPhone(tester, 'starter-050', size: window, textScale: scale);

        Rect rectOf(RenderObject object) {
          final box = object as RenderBox;
          return MatrixUtils.transformRect(
            box.getTransformTo(null),
            Offset.zero & box.size,
          );
        }

        /// The face of the [CourierMaterialSurface] [finder] finds: inside its
        /// rim and, where it draws one, its shadow.
        Rect faceOf(Finder finder) {
          final surface = tester.widget<CourierMaterialSurface>(finder);
          final rim = surface.rimWidth < 2.5 ? 2.5 : surface.rimWidth;
          final outer = rectOf(tester.renderObject(finder));
          return Rect.fromLTRB(
            outer.left + rim,
            outer.top + rim,
            outer.right - rim,
            outer.bottom - rim - (surface.drawShadow ? surface.shadowDepth : 0),
          );
        }

        // What is checked, the sentences it can say, and the top and the foot
        // of the room it has.
        final checks =
            <(String, RenderParagraph, List<String>, double, double)>[];

        // The status line, in the console.
        final status = find.text(text.status(SessionStatus.empty));
        final console = faceOf(
          find
              .ancestor(
                of: status,
                matching: find.byType(CourierMaterialSurface),
              )
              .last,
        );
        checks.add((
          'the status line',
          tester.renderObject<RenderParagraph>(status),
          [
            for (final value in SessionStatus.values)
              text.status(value, step: 12, total: 34),
            text.sectionFull(text.sectionMain),
            text.sectionFull(text.sectionProcedure1),
          ],
          console.top,
          console.bottom,
        ));

        // Each key's name, in its key.
        for (final words in [
          text.commandForward,
          text.commandLeft,
          text.commandRight,
          text.commandAction,
          text.commandProcedure1,
        ]) {
          final name = find.text(words);
          final key = faceOf(
            find
                .ancestor(
                  of: name,
                  matching: find.byType(CourierMaterialSurface),
                )
                .first,
          );
          checks.add((
            'a key',
            tester.renderObject<RenderParagraph>(name),
            [words],
            key.top,
            key.bottom,
          ));
        }

        // The note under P1, between P1's row and the keys.
        final p1 = rectOf(tester.renderObject(find.byType(ProgramStrip).last));
        final keys = rectOf(
          tester.renderObject(
            find
                .ancestor(
                  of: find.text(text.commandForward),
                  matching: find.byType(CourierPressSurface),
                )
                .first,
          ),
        );
        checks.add((
          'the note under P1',
          tester.renderObject<RenderParagraph>(find.text(text.callP1Explainer)),
          [text.callP1Explainer],
          p1.bottom,
          keys.top,
        ));

        // The count, on the plaque: every level's.
        final plaque = faceOf(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.byType(CourierMaterialSurface),
          ),
        );
        final levels = LevelCatalog.allPaths.length;
        checks.add((
          'the count',
          tester.renderObject<RenderParagraph>(
            find.text(text.levelOfCount(levels, levels)),
          ),
          [for (var n = 1; n <= levels; n++) text.levelOfCount(n, levels)],
          plaque.top,
          plaque.bottom,
        ));

        for (final (what, paragraph, sentences, top, bottom) in checks) {
          expect(
            paragraph.strutStyle,
            isNotNull,
            reason: '$what is set at the face\'s height at $scale',
          );
          final box = rectOf(paragraph);
          for (final words in sentences) {
            final ink = await inkPast(tester, paragraph, words);
            expect(
              box.top - ink.above - top,
              greaterThanOrEqualTo(1),
              reason: '$what at ${scale * 100}%: the top of "$words"',
            );
            expect(
              bottom - (box.bottom + ink.below),
              greaterThanOrEqualTo(1),
              reason: '$what at ${scale * 100}%: the foot of "$words"',
            );
          }
        }

        // The two tightest clearances in the design are between two pieces of
        // ink rather than between ink and a rim, so neither of the loops above
        // reaches them, and a layout rectangle excludes exactly the strokes
        // this is about. Both are measured from the drawn ink.

        // "مرکزی" against the count under it. The name stands in a FittedBox,
        // so what is drawn may be smaller than what is laid out.
        final strip = find.byType(ProgramStrip).first;
        final name = tester.renderObject<RenderParagraph>(
          find.descendant(of: strip, matching: find.text(text.sectionMain)),
        );
        final nameBox = rectOf(name);
        final shrunk = nameBox.height / name.size.height;
        final under = tester.renderObject<RenderParagraph>(
          find
              .descendant(
                of: strip,
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is Text &&
                      widget.data != null &&
                      widget.data != text.sectionMain &&
                      widget.data!.contains('/'),
                ),
              )
              .first,
        );
        final underBox = rectOf(under);
        final nameInk = await inkPast(tester, name, text.sectionMain);
        final underInk = await inkPast(tester, under, under.text.toPlainText());
        expect(
          (underBox.top - underInk.above) -
              (nameBox.bottom + nameInk.below * shrunk),
          greaterThanOrEqualTo(1),
          reason:
              'the tail of "${text.sectionMain}" at ${scale * 100}% against '
              'the count under it',
        );

        // The level's name against the face of the plaque. It is the one
        // label on the screen still set at the face's own height, and its
        // strokes climb further past the line box than any other's: level 29
        // is the tightest of the 50 (docs/VISUAL_DESIGN.md, Typography).
        for (final id in ['starter-014', 'starter-050']) {
          final shown = await pumpPhone(
            tester,
            id,
            size: window,
            textScale: scale,
          );
          final words = localisedLevelTitle(text, shown.id)!;
          final title = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.text(words),
            ),
          );
          final rim = faceOf(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.byType(CourierMaterialSurface),
            ),
          );
          final ink = await inkPast(tester, title, words);
          expect(
            (rectOf(title).top - ink.above) - rim.top,
            greaterThanOrEqualTo(1),
            reason: '$id at ${scale * 100}%: "$words" against the plaque',
          );
        }
        expect(tester.takeException(), isNull);
      }
    });

    /// The worst cell on each phone `board_fits_test` measures in English,
    /// over every level with its hint as the level opens -- every level rather
    /// than every shape, because in Urdu the console's height depends on the
    /// level's procedures as much as the board's does on its shape.
    ///
    /// **What the game does today, not what it should**, as there: the taller
    /// bar and status line of nastaliq come out of the board on a phone
    /// (docs/VISUAL_DESIGN.md, Typography), and the English floors are 15, 34,
    /// 46 and 49. With every label at the face's height they were 17, 30, 42
    /// and 45; the worst cells now are 20.6, 39.8, 51.7 and 54.5, all level 11.
    const floors = <(Size, double)>[
      (Size(360, 640), 20),
      (Size(390, 844), 39),
      (Size(412, 915), 51),
      (Size(430, 932), 54),
    ];

    /// The least a board in the column is left a cell while the level stands
    /// as it opened ([GameArrangement.boardFloor], D-074).
    const boardFloor = 20.0;

    testWidgets('a board in the column keeps $boardFloor dp a cell at every '
        'text size a phone offers', (tester) async {
      // The board used to be the pure remainder of the column: the instruction
      // band was offered unbounded height and whatever it took was gone. On
      // the two levels whose instruction is pinned open (D-027, D-066) that
      // left level 1 at 11.3 dp cells at 130% text and level 2 at 19.0, on the
      // first screen a new player sees. The band is now offered only the room
      // above this floor, and a pinned instruction that will not stand in it
      // shows its folded row instead.
      //
      // 100% is the `a board keeps 20 dp cells on a 360x640 phone` test above,
      // over the same catalogue; these are the two scales nothing measured.
      for (final scale in [1.15, 1.3]) {
        final shrunk = <String>[];
        for (final path in LevelCatalog.allPaths) {
          final id = path.split('/').last.replaceAll('.json', '');
          final level = await pumpPhone(tester, id, textScale: scale);
          final cell = cellOf(tester, level);
          if (cell < boardFloor) {
            shrunk.add('$id at ${scale * 100}%: ${cell.toStringAsFixed(1)} dp');
          }
          expect(tester.takeException(), isNull);
        }
        expect(shrunk, isEmpty, reason: shrunk.join('\n'));
      }
    });

    testWidgets('a pinned instruction that will not stand above the floor '
        'shows the folded row the other 48 levels show', (tester) async {
      // Nothing is cut, scrolled or hidden: the band becomes the same word,
      // bulb, chevron and tap every other level carries, at the same 1.35 em
      // strut, and the board comes out above the floor -- level 1 at 49.0 dp
      // against master's 48.3 and English's 57.3.
      final text = lookupAppLocalizations(urdu);
      for (final (id, cell) in [('starter-001', 49.0), ('starter-002', 35.8)]) {
        final level = await pumpPhone(tester, id, textScale: 1.3);
        final instruction = localisedLevelLine(text, level.id)!;
        expect(
          find.text(instruction),
          findsNothing,
          reason: '$id: the instruction is still taking the board',
        );
        expect(find.text(text.hint), findsOneWidget, reason: id);
        expect(bandHasChevron(tester), isTrue, reason: '$id: no way in');
        expect(bandHeight(tester), closeTo(57, 0.5), reason: id);
        expect(cellOf(tester, level), closeTo(cell, 0.5), reason: id);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('the fold is triggered by the room, not by the language or the '
        'level', (tester) async {
      // Wherever the instruction stands above the floor it is shown in full,
      // with no chevron and nothing to open -- which is every phone at the
      // normal and 115% text sizes, and 130% on a taller phone. Keyed to the
      // column as the level opened, never to the live console, so nothing the
      // player does in the console folds the manual under their hands.
      final text = lookupAppLocalizations(urdu);
      final cuts = <(Size, double)>[
        (const Size(360, 640), 1.0),
        (const Size(360, 640), 1.15),
        (const Size(390, 844), 1.3),
        (const Size(412, 915), 1.3),
      ];
      for (final (size, scale) in cuts) {
        for (final id in ['starter-001', 'starter-002']) {
          final level = await pumpPhone(
            tester,
            id,
            size: size,
            textScale: scale,
          );
          final where = '$id on $size at ${scale * 100}%';
          expect(
            find.text(localisedLevelLine(text, level.id)!),
            findsOneWidget,
            reason: '$where: the instruction folded where it had room',
          );
          expect(bandHasChevron(tester), isFalse, reason: where);
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('every word of a folded instruction is one tap away, and the '
        'tap gives back the screen it came from', (tester) async {
      // The fold is not a truncation: tapping it lays out every line at full
      // size, which is the state the level used to open in -- 11.3 and 19.0 dp
      // cells -- and tapping again gives the board back. `maxLines` never
      // fires on a phone: 0 of 590 measured rows had a truncated paragraph,
      // over all 50 levels at 100%, 115% and 130% text in Urdu and English.
      final text = lookupAppLocalizations(urdu);
      for (final (id, lines, band_, open, folded) in [
        ('starter-001', 3, 170.0, 11.3, 49.0),
        ('starter-002', 2, 124.0, 19.0, 35.8),
      ]) {
        final level = await pumpPhone(tester, id, textScale: 1.3);
        final instruction = localisedLevelLine(text, level.id)!;
        await tester.tap(find.text(text.hint));
        await tester.pumpAndSettle();

        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(instruction),
        );
        expect(
          lineTops(paragraph).length,
          lines,
          reason: '$id: lines laid out',
        );
        expect(
          paragraph.didExceedMaxLines,
          isFalse,
          reason: '$id: the manual is cut short',
        );
        expect(bandHeight(tester), closeTo(band_, 0.5), reason: id);
        expect(cellOf(tester, level), closeTo(open, 0.5), reason: id);
        // A pinned instruction that is showing keeps the panel it always had:
        // the chevron is width, and width is lines -- shown beside an opened
        // level 2 it re-wrapped two lines into three and took the board to
        // 7.5 dp cells. The way back is a tap on the panel, which the folded
        // row it came from taught and its Semantics still announces.
        expect(bandHasChevron(tester), isFalse, reason: id);

        await tester.tap(find.text(instruction));
        await tester.pumpAndSettle();
        expect(cellOf(tester, level), closeTo(folded, 0.5), reason: id);
        expect(find.text(text.hint), findsOneWidget, reason: id);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('the floor is not paid for by the keys or the console', (
      tester,
    ) async {
      // The room comes out of the band, which had no budget at all, and not
      // out of the console's cap: every key foot and every console height at
      // 130% is what it was before the floor existed.
      final text = lookupAppLocalizations(urdu);
      for (final (id, console, foot) in [
        ('starter-001', 333.0, -16.0),
        ('starter-002', 337.0, 30.0),
        ('starter-050', 337.0, 135.0),
      ]) {
        await pumpPhone(tester, id, textScale: 1.3);
        final render = tester.renderObject<RenderGameArrangement>(
          find.byType(GameArrangement),
        );
        var child = render.firstChild!;
        for (var i = 0; i < 3; i++) {
          child = render.childAfter(child)!;
        }
        expect(child.size.height, closeTo(console, 0.5), reason: '$id console');
        final row = firstKey(tester, text);
        expect(
          row.key.bottom - row.view.bottom,
          closeTo(foot, 0.5),
          reason: '$id: the first row of keys moved',
        );
        expect(tester.takeException(), isNull);
      }
    });

    for (final (size, floor) in floors) {
      final name = '${size.width.round()}x${size.height.round()}';
      testWidgets('a board keeps ${floor.round()} dp cells on a $name phone', (
        tester,
      ) async {
        final shrunk = <String>[];
        for (final path in LevelCatalog.allPaths) {
          final id = path.split('/').last.replaceAll('.json', '');
          final level = await pumpPhone(tester, id, size: size);
          final cell = cellOf(tester, level);
          if (cell < floor) {
            shrunk.add('$id: ${cell.toStringAsFixed(1)} dp');
          }
          expect(tester.takeException(), isNull);
        }
        expect(shrunk, isEmpty, reason: shrunk.join('\n'));
      });
    }

    testWidgets('a hint the player opened takes the room it needs, down to the '
        'cell the catalogue records', (tester) async {
      // A hint the player opened is their choice and takes the room it needs,
      // as it does in every language, so this state keeps no floor -- the floor
      // above is for the level as it opens. What the catalogue actually reaches
      // is recorded here rather than guessed: measured over all 50 levels at
      // 360x640 with the hint open, the worst cell is 7.7 dp at the normal
      // text size (levels 48, 49 and 50), 6.7 at 115% (16, 32, 34) and 5.0 at
      // 130% (11, 16, 26, 28, 32, 34). The levels below are the ones that
      // reach each. These are a measured consequence of a state the player asked
      // for, and they replace the 5.5 dp this test used to carry, which
      // recorded neither today's worst nor a size anyone had accepted.
      //
      // It catches the board being squeezed out altogether. Raise it if the
      // owner gives a number for an opened hint; do not read these as one.
      for (final (scale, worst) in [(1.0, 7.7), (1.15, 6.7), (1.3, 5.0)]) {
        for (final id in [
          'starter-001',
          'starter-011',
          'starter-016',
          'starter-050',
        ]) {
          final level = await pumpPhone(
            tester,
            id,
            textScale: scale,
            openHint: true,
          );
          expect(
            cellOf(tester, level),
            greaterThanOrEqualTo(worst),
            reason: '$id at ${scale * 100}% with its hint open',
          );
          expect(tester.takeException(), isNull);
        }
      }
    });

    testWidgets('the platform drawing every line bold does not push the band '
        'through its ceiling', (tester) async {
      // The fold is decided by measuring the instruction and asking whether it
      // stands in the room the floor leaves. Measured in the style it was
      // handed rather than the one `Text` draws it in, that measurement missed
      // the bold face the platform's large-text setting turns on -- 13% wider
      // in nastaliq, enough for a line more. The band was told it stands, was
      // given a ceiling it could not draw in, and ran over it: level 2 in Urdu
      // at 130% on a 360x752 phone overflowed by 46 dp, which paints a stripe
      // in debug and clips the last line in release.
      final text = lookupAppLocalizations(urdu);
      final level = await pumpPhone(
        tester,
        'starter-002',
        size: const Size(360, 752),
        textScale: 1.3,
        boldText: true,
      );
      expect(
        tester.takeException(),
        isNull,
        reason: 'the band overflowed its ceiling',
      );
      expect(find.text(text.hint), findsOneWidget, reason: 'it did not fold');
      expect(bandHeight(tester), closeTo(57, 0.5));
      expect(cellOf(tester, level), closeTo(36.8, 0.5));
    });

    testWidgets('raising the text size while standing on the level gives the '
        'same screen as entering it at that size', (tester) async {
      // The column as the level opened is memoised so that nothing the player
      // does during play moves the board (D-051, D-070). Changing the device's
      // text size is not the player playing: what was measured then describes
      // a column that is no longer on the screen. Keyed only by the level's
      // shape, the memo kept it, and level 1 in Urdu raised from 100% to 130%
      // stayed on its three-line band at 11.3 dp a cell -- the exact state the
      // floor exists to prevent -- where the same level entered fresh at 130%
      // folds and comes out at 49.0.
      //
      // One key and one level object across both pumps, so it is one State
      // and one BoardPlacement: as an Android font-size change reaches a
      // screen that is already up.
      Widget app(LevelDefinition level, int number, double scale) =>
          MaterialApp(
            locale: urdu,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: CourierTheme.build(),
            builder: CourierTheme.surface(
              (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: Theme(
                  data: CourierTheme.forLocale(Theme.of(context), urdu),
                  child: child!,
                ),
              ),
            ),
            home: GameScreen(
              // One key per level, and the same level object in both pumps, so
              // what carries over between them is one State on one level and
              // nothing else.
              key: ValueKey(level.id),
              level: level,
              levelNumber: number,
              levelCount: LevelCatalog.allPaths.length,
              onCompleted: (_) async {},
            ),
          );

      final text = lookupAppLocalizations(urdu);
      for (final (id, number, raised) in [
        ('starter-001', 1, 49.0),
        ('starter-002', 2, 35.8),
      ]) {
        tester.view.physicalSize = const Size(360 * 3, 640 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        final level = _bundled(id);
        await tester.pumpWidget(app(level, number, 1));
        await tester.pumpAndSettle();
        expect(
          find.text(text.hint),
          findsNothing,
          reason: '$id: it folded at the normal text size',
        );

        // Same key, same level, same State: only the text size moves.
        await tester.pumpWidget(app(level, number, 1.3));
        await tester.pumpAndSettle();
        expect(
          find.text(text.hint),
          findsOneWidget,
          reason: '$id: the band kept the height it measured at 100%',
        );
        expect(bandHeight(tester), closeTo(57, 0.5), reason: id);
        expect(
          cellOf(tester, level),
          closeTo(raised, 0.5),
          reason:
              '$id: raised in place is not the same screen as entered at '
              '130%',
        );
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('an instruction too long for the clamp folds rather than '
        'losing its end', (tester) async {
      // `_ObjectivePanel.maxLines` clamps the open band to four lines and
      // ellipsises past them. On a window with room to spare the band is laid
      // out with no ceiling at all, so nothing asked whether the instruction
      // fits -- and a fifth line went into three dots, on the one kind of
      // level whose line is the manual and cannot be opened for the rest. A
      // folded row is one tap from every word, so it is the better answer.
      //
      // 360x640 at the normal text size is deliberately the roomy case: the
      // ceiling there is 227 dp against a band asking 172, so it binds on
      // nothing. No bundled translation reaches five lines today (0 of 590
      // measured rows are cut), so this is measured on a level built for it.
      final long = _bundled('starter-001');
      final level = LevelDefinition(
        schemaVersion: long.schemaVersion,
        id: 'zz-long-instruction',
        packId: long.packId,
        title: long.title,
        // Four of this sentence is eight lines in a 360 dp column at the
        // normal text size, where the band draws four.
        instruction: List.filled(
          4,
          'نارنجی پارسل تک جائیں اور اسے سبز پلیٹ فارم پر رکھ دیں۔',
        ).join(' '),
        instructionPinned: true,
        width: long.width,
        height: long.height,
        robotStart: long.robotStart,
        robotDirection: long.robotDirection,
        parcelPosition: long.parcelPosition,
        dockPosition: long.dockPosition,
        walls: long.walls,
        allowedCommands: long.allowedCommands,
        instructionLimit: long.instructionLimit,
        procedureSlots: long.procedureSlots,
        parCommands: long.parCommands,
      );
      final text = lookupAppLocalizations(urdu);
      await pumpPhone(tester, 'starter-001', level: level);
      expect(
        find.text(level.instruction),
        findsNothing,
        reason: 'the band kept an instruction it can only show part of',
      );
      expect(find.text(text.hint), findsOneWidget);
      expect(bandHasChevron(tester), isTrue, reason: 'no way in');
      final shown = tester.renderObject<RenderParagraph>(find.text(text.hint));
      expect(shown.didExceedMaxLines, isFalse);
      expect(cellOf(tester, level), greaterThanOrEqualTo(20.0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a folded manual is read out as the manual, not as a hidden '
        'hint', (tester) async {
      // "Hint, hidden. Activate to read it." is right for the 48 levels whose
      // line points at the answer. On the two levels that teach the controls
      // the line is the manual (D-027, D-066) and the fold is room being made
      // for the board, not an answer being kept back -- so a screen-reader
      // user at 130% text in Urdu, which is exactly the large-text and
      // assistive-technology overlap, was the one reader not read the manual.
      final text = lookupAppLocalizations(urdu);
      final handle = tester.ensureSemantics();
      for (final id in ['starter-001', 'starter-002']) {
        final level = await pumpPhone(tester, id, textScale: 1.3);
        final instruction = localisedLevelLine(text, level.id)!;
        expect(find.text(text.hint), findsOneWidget, reason: '$id: no fold');
        expect(
          find.bySemanticsLabel(text.objective(instruction)),
          findsOneWidget,
          reason: '$id: the folded manual announces itself as a hidden hint',
        );
        expect(
          find.bySemanticsLabel(text.hintHidden),
          findsNothing,
          reason: '$id: the manual is not an answer being withheld',
        );
        expect(tester.takeException(), isNull);
      }
      handle.dispose();
    });

    testWidgets('a pinned band is a Tab stop with a ring round it, folded and '
        'open both', (tester) async {
      // The fold gives the band a control, and D-069 says every control is a
      // Tab stop with a ring round it. Once the fold has been opened the
      // chevron goes -- the chevron is width and width is lines, and beside an
      // opened level 2 it wrapped two lines into three and took the board to
      // 7.5 dp a cell -- so the keyboard round and the ring are the whole of
      // the visible affordance for getting back to the board.
      final text = lookupAppLocalizations(urdu);
      for (final id in ['starter-001', 'starter-002']) {
        await pumpPhone(tester, id, textScale: 1.3);
        final instruction = localisedLevelLine(text, _bundled(id).id)!;
        for (final state in ['folded', 'open']) {
          if (state == 'open') {
            await tester.tap(find.text(text.hint));
            await tester.pumpAndSettle();
            expect(find.text(instruction), findsOneWidget, reason: id);
          }
          final where = '$id, $state';
          var found = false;
          for (var step = 0; step < 40 && !found; step++) {
            await tester.sendKeyEvent(LogicalKeyboardKey.tab);
            await tester.pumpAndSettle();
            final focus = FocusManager.instance.primaryFocus!;
            found = tester.getRect(band).contains(focus.rect.center);
          }
          expect(found, isTrue, reason: '$where: Tab never reached the band');
          final rings = litRings(tester);
          expect(rings, hasLength(1), reason: '$where: one ring on screen');
          expect(
            rings.single.contains(
              FocusManager.instance.primaryFocus!.rect.center,
            ),
            isTrue,
            reason: '$where: no ring round the band',
          );
        }
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('on a phone on its side, where the board stands beside the column', () {
    /// A window with room beside the column, which everything else in this
    /// file lacks: every other size here is a phone held upright, and the
    /// branch's own control table covers 360x640 and 390x844 only. The two
    /// findings below are both invisible on an upright phone.
    const beside = Size(844, 390);

    testWidgets('the console never paints over the instruction band, in any '
        'language', (tester) async {
      // The console is pinned to the foot of the window (D-070), so a console
      // offered more room than there is under the band does not scroll or
      // clip: it grows upward, over the band. Beside the board there is no
      // board in the column to keep room for, so it may have everything under
      // the band -- under the band as it stands now, not as the level opened
      // it. Capped on the opened height, a band the player has since opened
      // was painted over by 18 dp in English, 25 in Hindi, 35 in Arabic and 67
      // in Urdu, at 130% text on this window.
      for (final locale in [english, urdu, arabic, hindi]) {
        for (final scale in [1.0, 1.3]) {
          for (final id in ['starter-010', 'starter-029']) {
            await pumpPhone(
              tester,
              id,
              size: beside,
              locale: locale,
              textScale: scale,
              openHint: true,
            );
            final where =
                '$id on $beside at ${scale * 100}% in ${locale.languageCode}';
            expect(
              arrangementOf(tester),
              BoardArrangement.horizontal,
              reason: '$where: not the arrangement this is about',
            );
            expect(
              consoleOverBand(tester),
              closeTo(0, 0.5),
              reason: '$where: the console is over the open band',
            );
            expect(tester.takeException(), isNull);
          }
        }
      }
    });

    testWidgets('a board beside the column never folds the manual, because '
        'folding it buys the board nothing', (tester) async {
      // The floor is a claim on the column's height, and a board standing
      // beside the column takes none of it. A ceiling there hid the manual and
      // bought exactly 0 dp: level 1 is 60.0 dp a cell and level 2 45.0,
      // folded or not, at every text size. The cost of not folding is the
      // console's, and it is recorded in docs/VISUAL_DESIGN.md rather than
      // paid by the manual.
      final text = lookupAppLocalizations(urdu);
      for (final (id, cell) in [('starter-001', 60.0), ('starter-002', 45.0)]) {
        for (final scale in [1.0, 1.15, 1.3]) {
          final level = await pumpPhone(
            tester,
            id,
            size: beside,
            textScale: scale,
          );
          final where = '$id on $beside at ${scale * 100}%';
          expect(
            arrangementOf(tester),
            BoardArrangement.horizontal,
            reason: '$where: not the arrangement this is about',
          );
          expect(
            find.text(localisedLevelLine(text, level.id)!),
            findsOneWidget,
            reason: '$where: the manual folded for a board it cannot help',
          );
          expect(bandHasChevron(tester), isFalse, reason: where);
          expect(cellOf(tester, level), closeTo(cell, 0.5), reason: where);
          expect(tester.takeException(), isNull);
        }
      }
    });
  });

  group("on a phone with the system's own bars in the way", () {
    /// Every other window in this file is measured at zero system insets,
    /// which no phone has: a real one loses 60-75 dp to a status bar and a
    /// gesture bar, and both come off the column the band and the board share.
    /// So the floor, which is a claim in dp, and the fold, which turns on a
    /// threshold, are each measured once with a phone's furniture in the way.
    testWidgets('the board keeps its floor with a status bar and a gesture '
        'bar taking their share', (tester) async {
      final shrunk = <String>[];
      for (final scale in [1.0, 1.15, 1.3]) {
        for (final path in LevelCatalog.allPaths) {
          final id = path.split('/').last.replaceAll('.json', '');
          final level = await pumpPhone(
            tester,
            id,
            textScale: scale,
            insets: deviceInsets,
          );
          final cell = cellOf(tester, level);
          if (cell < 20) {
            shrunk.add('$id at ${scale * 100}%: ${cell.toStringAsFixed(1)} dp');
          }
          expect(tester.takeException(), isNull);
        }
      }
      expect(shrunk, isEmpty, reason: shrunk.join('\n'));
    });

    testWidgets('the fold is decided on the room the window actually leaves', (
      tester,
    ) async {
      // What the insets buy is not a smaller board but an earlier fold: the
      // bar grows from 94 to 142 dp and level 1 at 115% folds on a 360x640
      // phone where at zero insets it stands on three lines at 24.3 dp a cell.
      // So "the fold fires on exactly two rows" is a statement about a window
      // with no system bars, and the rule underneath it is the room, measured
      // (D-074).
      final text = lookupAppLocalizations(urdu);
      for (final (size, scale, folds, cell) in [
        (const Size(360, 640), 1.15, true, 48.7),
        (const Size(360, 640), 1.3, true, 47.7),
        // A taller phone keeps the room for all three lines, and the floor is
        // not reached: 20.3 dp a cell, 0.3 above it, with no fold.
        (const Size(360, 700), 1.15, false, 20.3),
        (const Size(390, 844), 1.3, false, 55.3),
        (const Size(412, 915), 1.3, false, 94.3),
      ]) {
        final level = await pumpPhone(
          tester,
          'starter-001',
          size: size,
          textScale: scale,
          insets: deviceInsets,
        );
        final where = 'level 1 on $size at ${scale * 100}% with device insets';
        expect(
          find.text(text.hint),
          folds ? findsOneWidget : findsNothing,
          reason: where,
        );
        expect(cellOf(tester, level), closeTo(cell, 0.5), reason: where);
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('on a phone, in every other script', () {
    /// The bands and the board on the two levels whose instruction is pinned,
    /// on the three phones this file measures, at every text size -- recorded
    /// from a run on the tree before the board kept a floor
    /// ([GameArrangement.boardFloor], D-074).
    ///
    /// The floor and the fold are gated on [CourierTheme.linesFromFace], which
    /// is true for nastaliq and for nothing else, so every figure here has to
    /// be the one it was. Nothing else committed measures a non-Urdu board at
    /// 115% or 130% text on a phone, which is exactly where a script-blind
    /// board floor would show up.
    const recorded =
        <
          String,
          ({
            double bar,
            double band,
            double board,
            double console,
            double cell,
            bool turned,
          })
        >{
          'L1 360x640 100% ar': (
            bar: 68.0,
            band: 78.0,
            board: 229.0,
            console: 265.0,
            cell: 76.3,
            turned: true,
          ),
          'L1 360x640 100% en': (
            bar: 68.0,
            band: 89.0,
            board: 222.0,
            console: 261.0,
            cell: 74.0,
            turned: true,
          ),
          'L1 360x640 100% hi': (
            bar: 68.0,
            band: 70.0,
            board: 241.0,
            console: 261.0,
            cell: 80.3,
            turned: true,
          ),
          'L1 360x640 115% ar': (
            bar: 68.0,
            band: 86.0,
            board: 217.0,
            console: 269.0,
            cell: 72.3,
            turned: true,
          ),
          'L1 360x640 115% en': (
            bar: 68.0,
            band: 98.0,
            board: 187.0,
            console: 287.0,
            cell: 62.3,
            turned: true,
          ),
          'L1 360x640 115% hi': (
            bar: 68.0,
            band: 98.0,
            board: 187.0,
            console: 287.0,
            cell: 62.3,
            turned: true,
          ),
          'L1 360x640 130% ar': (
            bar: 68.0,
            band: 122.0,
            board: 115.0,
            console: 335.0,
            cell: 38.3,
            turned: true,
          ),
          'L1 360x640 130% en': (
            bar: 68.0,
            band: 107.0,
            board: 172.0,
            console: 293.0,
            cell: 57.3,
            turned: true,
          ),
          'L1 360x640 130% hi': (
            bar: 68.0,
            band: 107.0,
            board: 172.0,
            console: 293.0,
            cell: 57.3,
            turned: true,
          ),
          'L1 390x844 100% ar': (
            bar: 68.0,
            band: 78.0,
            board: 384.0,
            console: 265.0,
            cell: 96.0,
            turned: false,
          ),
          'L1 390x844 100% en': (
            bar: 68.0,
            band: 70.0,
            board: 384.0,
            console: 261.0,
            cell: 96.0,
            turned: false,
          ),
          'L1 390x844 100% hi': (
            bar: 68.0,
            band: 70.0,
            board: 384.0,
            console: 261.0,
            cell: 96.0,
            turned: false,
          ),
          'L1 390x844 115% ar': (
            bar: 68.0,
            band: 86.0,
            board: 384.0,
            console: 269.0,
            cell: 96.0,
            turned: false,
          ),
          'L1 390x844 115% en': (
            bar: 68.0,
            band: 98.0,
            board: 384.0,
            console: 287.0,
            cell: 96.0,
            turned: false,
          ),
          'L1 390x844 115% hi': (
            bar: 68.0,
            band: 76.0,
            board: 384.0,
            console: 287.0,
            cell: 96.0,
            turned: false,
          ),
          'L1 390x844 130% ar': (
            bar: 68.0,
            band: 92.0,
            board: 384.0,
            console: 273.0,
            cell: 96.0,
            turned: false,
          ),
          'L1 390x844 130% en': (
            bar: 68.0,
            band: 107.0,
            board: 288.0,
            console: 293.0,
            cell: 96.0,
            turned: true,
          ),
          'L1 390x844 130% hi': (
            bar: 68.0,
            band: 107.0,
            board: 288.0,
            console: 293.0,
            cell: 96.0,
            turned: true,
          ),
          'L1 412x915 100% ar': (
            bar: 68.0,
            band: 78.0,
            board: 384.0,
            console: 265.0,
            cell: 96.0,
            turned: false,
          ),
          'L1 412x915 100% en': (
            bar: 68.0,
            band: 70.0,
            board: 384.0,
            console: 261.0,
            cell: 96.0,
            turned: false,
          ),
          'L1 412x915 100% hi': (
            bar: 68.0,
            band: 70.0,
            board: 384.0,
            console: 261.0,
            cell: 96.0,
            turned: false,
          ),
          'L1 412x915 115% ar': (
            bar: 68.0,
            band: 86.0,
            board: 384.0,
            console: 269.0,
            cell: 96.0,
            turned: false,
          ),
          'L1 412x915 115% en': (
            bar: 68.0,
            band: 98.0,
            board: 384.0,
            console: 264.0,
            cell: 96.0,
            turned: false,
          ),
          'L1 412x915 115% hi': (
            bar: 68.0,
            band: 76.0,
            board: 384.0,
            console: 264.0,
            cell: 96.0,
            turned: false,
          ),
          'L1 412x915 130% ar': (
            bar: 68.0,
            band: 92.0,
            board: 384.0,
            console: 273.0,
            cell: 96.0,
            turned: false,
          ),
          'L1 412x915 130% en': (
            bar: 68.0,
            band: 107.0,
            board: 384.0,
            console: 293.0,
            cell: 96.0,
            turned: false,
          ),
          'L1 412x915 130% hi': (
            bar: 68.0,
            band: 107.0,
            board: 384.0,
            console: 293.0,
            cell: 96.0,
            turned: false,
          ),
          'L2 360x640 100% ar': (
            bar: 68.0,
            band: 78.0,
            board: 122.0,
            console: 372.0,
            cell: 30.5,
            turned: false,
          ),
          'L2 360x640 100% en': (
            bar: 68.0,
            band: 89.0,
            board: 111.0,
            console: 372.0,
            cell: 27.8,
            turned: false,
          ),
          'L2 360x640 100% hi': (
            bar: 68.0,
            band: 70.0,
            board: 130.0,
            console: 372.0,
            cell: 32.5,
            turned: false,
          ),
          'L2 360x640 115% ar': (
            bar: 68.0,
            band: 86.0,
            board: 114.0,
            console: 372.0,
            cell: 28.5,
            turned: false,
          ),
          'L2 360x640 115% en': (
            bar: 68.0,
            band: 98.0,
            board: 102.0,
            console: 372.0,
            cell: 25.5,
            turned: false,
          ),
          'L2 360x640 115% hi': (
            bar: 68.0,
            band: 98.0,
            board: 102.0,
            console: 372.0,
            cell: 25.5,
            turned: false,
          ),
          'L2 360x640 130% ar': (
            bar: 68.0,
            band: 92.0,
            board: 108.0,
            console: 372.0,
            cell: 27.0,
            turned: false,
          ),
          'L2 360x640 130% en': (
            bar: 68.0,
            band: 107.0,
            board: 93.0,
            console: 372.0,
            cell: 23.3,
            turned: false,
          ),
          'L2 360x640 130% hi': (
            bar: 68.0,
            band: 107.0,
            board: 93.0,
            console: 372.0,
            cell: 23.3,
            turned: false,
          ),
          'L2 390x844 100% ar': (
            bar: 68.0,
            band: 78.0,
            board: 321.0,
            console: 377.0,
            cell: 80.3,
            turned: false,
          ),
          'L2 390x844 100% en': (
            bar: 68.0,
            band: 89.0,
            board: 314.0,
            console: 373.0,
            cell: 78.5,
            turned: false,
          ),
          'L2 390x844 100% hi': (
            bar: 68.0,
            band: 70.0,
            board: 384.0,
            console: 311.0,
            cell: 96.0,
            turned: false,
          ),
          'L2 390x844 115% ar': (
            bar: 68.0,
            band: 86.0,
            board: 309.0,
            console: 381.0,
            cell: 77.3,
            turned: false,
          ),
          'L2 390x844 115% en': (
            bar: 68.0,
            band: 98.0,
            board: 279.0,
            console: 399.0,
            cell: 69.8,
            turned: false,
          ),
          'L2 390x844 115% hi': (
            bar: 68.0,
            band: 76.0,
            board: 363.0,
            console: 337.0,
            cell: 90.8,
            turned: false,
          ),
          'L2 390x844 130% ar': (
            bar: 68.0,
            band: 92.0,
            board: 299.0,
            console: 385.0,
            cell: 74.8,
            turned: false,
          ),
          'L2 390x844 130% en': (
            bar: 68.0,
            band: 107.0,
            board: 264.0,
            console: 405.0,
            cell: 66.0,
            turned: false,
          ),
          'L2 390x844 130% hi': (
            bar: 68.0,
            band: 107.0,
            board: 264.0,
            console: 405.0,
            cell: 66.0,
            turned: false,
          ),
          'L2 412x915 100% ar': (
            bar: 68.0,
            band: 78.0,
            board: 384.0,
            console: 377.0,
            cell: 96.0,
            turned: false,
          ),
          'L2 412x915 100% en': (
            bar: 68.0,
            band: 70.0,
            board: 384.0,
            console: 373.0,
            cell: 96.0,
            turned: false,
          ),
          'L2 412x915 100% hi': (
            bar: 68.0,
            band: 70.0,
            board: 384.0,
            console: 311.0,
            cell: 96.0,
            turned: false,
          ),
          'L2 412x915 115% ar': (
            bar: 68.0,
            band: 86.0,
            board: 380.0,
            console: 381.0,
            cell: 95.0,
            turned: false,
          ),
          'L2 412x915 115% en': (
            bar: 68.0,
            band: 98.0,
            board: 373.0,
            console: 376.0,
            cell: 93.3,
            turned: false,
          ),
          'L2 412x915 115% hi': (
            bar: 68.0,
            band: 76.0,
            board: 384.0,
            console: 314.0,
            cell: 96.0,
            turned: false,
          ),
          'L2 412x915 130% ar': (
            bar: 68.0,
            band: 92.0,
            board: 370.0,
            console: 385.0,
            cell: 92.5,
            turned: false,
          ),
          'L2 412x915 130% en': (
            bar: 68.0,
            band: 107.0,
            board: 335.0,
            console: 405.0,
            cell: 83.8,
            turned: false,
          ),
          'L2 412x915 130% hi': (
            bar: 68.0,
            band: 82.0,
            board: 384.0,
            console: 343.0,
            cell: 96.0,
            turned: false,
          ),
        };

    testWidgets('keeps the band and the board it had, at every text size', (
      tester,
    ) async {
      for (final entry in recorded.entries) {
        final parts = entry.key.split(' ');
        final id = 'starter-00${parts[0].substring(1)}';
        final window = parts[1].split('x');
        final size = Size(double.parse(window[0]), double.parse(window[1]));
        final scale = int.parse(parts[2].replaceAll('%', '')) / 100;
        final locale = Locale(parts[3]);
        final want = entry.value;

        final level = await pumpPhone(
          tester,
          id,
          size: size,
          locale: locale,
          textScale: scale,
        );
        final render = tester.renderObject<RenderGameArrangement>(
          find.byType(GameArrangement),
        );
        final header = render.firstChild!;
        final hint = render.childAfter(header)!;
        final board = render.childAfter(hint)!;
        final console = render.childAfter(board)!;
        final where = entry.key;
        expect(
          header.size.height,
          closeTo(want.bar, 0.1),
          reason: '$where bar',
        );
        expect(
          hint.size.height,
          closeTo(want.band, 0.1),
          reason: '$where band',
        );
        expect(
          board.size.height,
          closeTo(want.board, 0.1),
          reason: '$where board',
        );
        expect(
          console.size.height,
          closeTo(want.console, 0.1),
          reason: '$where console',
        );
        expect(cellOf(tester, level), closeTo(want.cell, 0.1), reason: where);
        expect(
          tester.widget<BoardView>(find.byType(BoardView)).turned,
          want.turned,
          reason: '$where turn',
        );

        // The band is a pinned instruction, as it always was: no floor was
        // handed to the arrangement, nothing folded, and nothing scrolls.
        expect(
          tester
              .widget<GameArrangement>(find.byType(GameArrangement))
              .boardFloor,
          0,
          reason: '$where: a floor reached another script',
        );
        expect(bandHasChevron(tester), isFalse, reason: where);
        expect(
          find.descendant(of: band, matching: find.byType(Scrollable)),
          findsNothing,
          reason: '$where: the manual became a scroll box',
        );
        expect(tester.takeException(), isNull);
      }
    });
  });
}

/// Whether [ring]'s painter actually draws its line, rather than standing
/// unlit round an unfocused control.
bool _paintsRing(Element ring, Color accent) {
  final box = ring.renderObject! as RenderBox;
  final painter = (ring.widget as CustomPaint).foregroundPainter!;
  void draw(Canvas canvas) => painter.paint(canvas, box.size);
  for (final pattern in [
    paints..rrect(color: accent, strokeWidth: 2.5, style: PaintingStyle.stroke),
    paints
      ..circle(color: accent, strokeWidth: 2.5, style: PaintingStyle.stroke),
  ]) {
    try {
      expect(draw, pattern);
      return true;
    } on TestFailure {
      continue;
    }
  }
  return false;
}

/// How far the strokes of [words] stand above and below the line box
/// [paragraph] gives a line, set as [paragraph] sets its own.
Future<({double above, double below})> inkPast(
  WidgetTester tester,
  RenderParagraph paragraph,
  String words,
) async {
  // Four pixels to the dp, with room above and below for strokes to climb.
  const pixels = 4.0;
  const margin = 100.0;
  final painter = TextPainter(
    text: TextSpan(text: words, style: paragraph.text.style),
    textDirection: paragraph.textDirection,
    textScaler: TextScaler.linear(paragraph.textScaler.scale(pixels)),
    strutStyle: paragraph.strutStyle,
    maxLines: 1,
  )..layout();
  final width = painter.width.ceil();
  final height = (painter.height + 2 * margin).ceil();
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), const Offset(0, margin));
  final picture = recorder.endRecording();
  final lineHeight = painter.height;
  painter.dispose();
  late ({double above, double below}) result;
  await tester.runAsync(() async {
    final image = await picture.toImage(width, height);
    final data = (await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    ))!;
    image.dispose();
    int? first;
    var last = 0;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (data.getUint8((y * width + x) * 4 + 3) > 40) {
          first ??= y;
          last = y + 1;
          break;
        }
      }
    }
    result = (
      above: (margin - first!) / pixels,
      below: (last - margin - lineHeight) / pixels,
    );
  });
  picture.dispose();
  return result;
}

LevelDefinition _bundled(String id) {
  final path = LevelCatalog.allPaths.firstWhere(
    (path) => path.endsWith('/$id.json'),
  );
  return const LevelLoader().decode(
    File(path).readAsStringSync(),
    sourceName: id,
  );
}
