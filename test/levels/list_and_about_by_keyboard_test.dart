import 'package:courier_bot/app/app.dart';
import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:courier_bot/l10n/languages.dart';
import 'package:courier_bot/levels/about_screen.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_select_screen.dart';
import 'package:courier_bot/persistence/progress_repository.dart';
import 'package:courier_bot/persistence/progress_state.dart';
import 'package:courier_bot/progression/progression_controller.dart';
import 'package:courier_bot/theme/courier_colors.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:courier_bot/theme/focus_ring.dart';
import 'package:courier_bot/theme/script_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// The level list and the About screen with the keyboard alone (D-069).
///
/// Tab reaches every control in reading order and shows a ring round it,
/// Enter and Space press it, Esc is the back arrow, and coming back to the
/// list puts the keyboard back on what opened the screen.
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

  for (final (window, locale) in const [
    (Size(1280, 800), Locale('en')),
    (Size(390, 844), Locale('en')),
    (Size(1280, 800), Locale('ar')),
  ]) {
    final name =
        '${window.width.toInt()}x${window.height.toInt()} '
        '${locale.languageCode}';

    testWidgets('the level list by keys alone, $name', (tester) async {
      tester.view.physicalSize = window;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final text = lookupAppLocalizations(locale);
      await tester.pumpWidget(await _app(locale));
      await tester.pumpAndSettle();

      final about = find.bySemanticsLabel(text.about);
      final globe = find.byIcon(Icons.language);
      Finder card(int number) => find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label ==
                text.levelCardNotSolved(number, 'Level $number'),
      );

      // About, the globe, then every level, top to bottom, and Tab comes
      // round to the top again.
      final order = <Finder>[about, globe, card(1), card(2), card(3)];
      for (final (index, expected) in [...order, order.first].indexed) {
        await _press(tester, LogicalKeyboardKey.tab);
        _expectFocusOn(tester, expected, reason: 'stop ${index + 1}');
        _expectOneRingOnFocus(tester);
      }
      // Right to left in Arabic: the About i stands to the right of the globe.
      final aboutAt = tester.getCenter(about).dx;
      final globeAt = tester.getCenter(globe).dx;
      expect(
        locale.languageCode == 'ar' ? aboutAt > globeAt : aboutAt < globeAt,
        isTrue,
      );

      // Enter on the second card opens the second level.
      await _press(tester, LogicalKeyboardKey.tab);
      await _press(tester, LogicalKeyboardKey.tab);
      await _press(tester, LogicalKeyboardKey.tab);
      _expectFocusOn(tester, card(2));
      await _press(tester, LogicalKeyboardKey.enter);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<GameScreen>(find.byType(GameScreen)).levelNumber, 2);

      // Esc goes back, and the keyboard is on the card that opened it.
      await _press(tester, LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(GameScreen), findsNothing);
      _expectFocusOn(tester, card(2));
      _expectOneRingOnFocus(tester);

      // Space presses a card as Enter does; the first level teaches, so its
      // arrow bounces and the screen never settles.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await _press(tester, LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      _expectFocusOn(tester, card(1));
      await _press(tester, LogicalKeyboardKey.space);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<GameScreen>(find.byType(GameScreen)).levelNumber, 1);
      // Back by the header's arrow, the first stop on the level.
      await _press(tester, LogicalKeyboardKey.tab);
      _expectFocusOn(tester, find.byIcon(Icons.arrow_back));
      _expectOneRingOnFocus(tester);
      await _press(tester, LogicalKeyboardKey.enter);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(GameScreen), findsNothing);

      // The About screen, and back from it with Esc.
      for (var i = 0; i < 10; i++) {
        if (_focusIsOn(tester, about)) break;
        await _press(tester, LogicalKeyboardKey.tab);
      }
      _expectFocusOn(tester, about);
      await _press(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(AboutScreen), findsOneWidget);
      await _press(tester, LogicalKeyboardKey.tab);
      _expectFocusOn(tester, find.byIcon(Icons.arrow_back));
      _expectOneRingOnFocus(tester);
      await _press(tester, LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(AboutScreen), findsNothing);
      _expectFocusOn(tester, about);

      // The globe opens the languages, and Esc puts them away again.
      await _press(tester, LogicalKeyboardKey.tab);
      _expectFocusOn(tester, globe);
      await _press(tester, LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('中文'), findsOneWidget);
      await _press(tester, LogicalKeyboardKey.tab);
      _expectOneRingOnFocus(tester);
      await _press(tester, LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('中文'), findsNothing);
      _expectFocusOn(tester, globe);
    });
  }

  for (final browser in [false, true]) {
    testWidgets('the About screen by keys alone'
        '${browser ? ', as a browser sends them' : ''}', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final text = lookupAppLocalizations(const Locale('en'));
      final opened = <Uri>[];
      await tester.pumpWidget(
        MaterialApp(
          shortcuts: browser ? _browserShortcuts() : null,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: CourierTheme.build(),
          home: AboutScreen(
            open: (uri) async {
              opened.add(uri);
              return true;
            },
            contactUrl: _issues,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final back = find.byIcon(Icons.arrow_back);
      final privacy = find.bySemanticsLabel(
        '${text.aboutPrivacy}\n${text.aboutPrivacyCounts}',
      );
      final contact = find.bySemanticsLabel(
        '${text.aboutContact}\n'
        '${AboutScreen.shownAddress(Uri.parse(_issues))}',
      );
      final licences = find.bySemanticsLabel(text.aboutLicences);
      for (final (index, expected) in [
        back,
        privacy,
        contact,
        licences,
        back,
      ].indexed) {
        await _press(tester, LogicalKeyboardKey.tab);
        _expectFocusOn(tester, expected, reason: 'stop ${index + 1}');
        _expectOneRingOnFocus(tester);
      }

      // Space and Enter both press a row.
      await _press(tester, LogicalKeyboardKey.tab);
      await _press(tester, LogicalKeyboardKey.space);
      await _press(tester, LogicalKeyboardKey.tab);
      await _press(tester, LogicalKeyboardKey.enter);
      expect(opened, [AboutScreen.privacyPage, Uri.parse(_issues)]);
      _expectOneRingOnFocus(tester);
    });
  }

  testWidgets('Enter as a browser sends it opens a level', (tester) async {
    // The web build runs in a browser, where Flutter sends Enter as
    // ButtonActivateIntent, not the ActivateIntent these tests get on the VM.
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final text = lookupAppLocalizations(const Locale('en'));
    await tester.pumpWidget(
      MaterialApp(
        shortcuts: _browserShortcuts(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: LevelSelectScreen(
          progression: await _progression(count: 3),
          language: LocaleController(SharedPreferencesAsync()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final second = find.bySemanticsLabel(text.levelCardNotSolved(2, 'Level 2'));
    for (var i = 0; i < 4 && !_focusIsOn(tester, second); i++) {
      await _press(tester, LogicalKeyboardKey.tab);
    }
    _expectFocusOn(tester, second);
    await _press(tester, LogicalKeyboardKey.enter);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<GameScreen>(find.byType(GameScreen)).levelNumber, 2);
  });

  for (final window in const [Size(1280, 800), Size(390, 844)]) {
    testWidgets('a card below the fold shows its whole ring, '
        '${window.width.toInt()}x${window.height.toInt()}', (tester) async {
      tester.view.physicalSize = window;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(await _app(const Locale('en'), count: 14));
      await tester.pumpAndSettle();
      final list = tester.getRect(find.byType(CustomScrollView));
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;

      // Down every card and the header's two icons, and back up again. Tab
      // scrolls each control just into view; the ring round it, which stands
      // outside it, must come too, and not end on the edge that clips it.
      var scrolled = false;
      Future<void> check(String stop) async {
        await tester.pumpAndSettle();
        scrolled = scrolled || position.pixels > 0;
        final ring = _ringLine(tester);
        expect(
          ring.top >= list.top + CourierFocusRing.clearance &&
              ring.bottom <= list.bottom - CourierFocusRing.clearance,
          isTrue,
          reason: '$stop: ring $ring is not clear of the edges of $list',
        );
      }

      for (var i = 1; i <= 16; i++) {
        await _press(tester, LogicalKeyboardKey.tab);
        await check('Tab $i');
      }
      expect(scrolled, isTrue, reason: 'the list is longer than the window');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      for (var i = 1; i <= 16; i++) {
        await _press(tester, LogicalKeyboardKey.tab);
        await check('Shift+Tab $i');
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    });
  }
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
  await tester.pump();
}

bool _focusIsOn(WidgetTester tester, Finder control) {
  final centre = FocusManager.instance.primaryFocus!.rect.center;
  return control
      .evaluate()
      .map((e) => e.renderObject! as RenderBox)
      .any(
        (box) => (box.localToGlobal(Offset.zero) & box.size).contains(centre),
      );
}

void _expectFocusOn(WidgetTester tester, Finder control, {String? reason}) {
  expect(
    _focusIsOn(tester, control),
    isTrue,
    reason:
        '${reason ?? 'focus'} is on ${FocusManager.instance.primaryFocus} '
        'at ${FocusManager.instance.primaryFocus?.rect}, not on $control',
  );
}

/// Where the one ring painted ends: its line, not the control inside it.
Rect _ringLine(WidgetTester tester) {
  final accent = CourierColors.standard.accent;
  final lines = <Rect>[];
  for (final element
      in find
          .byWidgetPredicate(
            (widget) =>
                widget is CustomPaint &&
                widget.foregroundPainter.runtimeType.toString() ==
                    '_FocusRingPainter',
          )
          .evaluate()) {
    final box = element.renderObject! as RenderBox;
    final painter = (element.widget as CustomPaint).foregroundPainter!;
    final ring = element.findAncestorWidgetOfExactType<CourierFocusRing>()!;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    void draw(Canvas canvas) => painter.paint(canvas, box.size);
    try {
      expect(
        draw,
        paints..rrect(
          color: accent,
          strokeWidth: CourierFocusRing.stroke,
          style: PaintingStyle.stroke,
        ),
      );
      lines.add(rect.inflate(ring.outset + CourierFocusRing.stroke));
      continue;
    } on TestFailure {
      // Not a rounded ring, or not drawn.
    }
    try {
      expect(
        draw,
        paints..circle(
          color: accent,
          strokeWidth: CourierFocusRing.stroke,
          style: PaintingStyle.stroke,
        ),
      );
      const half = CourierFocusRing.stroke / 2;
      lines.add(
        Rect.fromCircle(
          center: rect.center,
          radius:
              (ring.circleRadius ?? rect.longestSide / 2 + ring.outset + half) +
              half,
        ),
      );
    } on TestFailure {
      // Not drawn.
    }
  }
  expect(lines, hasLength(1), reason: 'one ring on screen');
  return lines.single;
}

/// Flutter's keys in a browser, which is where the web build runs:
/// Enter is ButtonActivateIntent there, and Space tries ActivateIntent first.
Map<ShortcutActivator, Intent> _browserShortcuts() => {
  ...WidgetsApp.defaultShortcuts,
  const SingleActivator(LogicalKeyboardKey.space): const PrioritizedIntents(
    orderedIntents: [
      ActivateIntent(),
      ScrollIntent(
        direction: AxisDirection.down,
        type: ScrollIncrementType.page,
      ),
    ],
  ),
  const SingleActivator(LogicalKeyboardKey.enter): const ButtonActivateIntent(),
  const SingleActivator(LogicalKeyboardKey.numpadEnter):
      const ButtonActivateIntent(),
};

/// One ring painted, and round the focused control.
void _expectOneRingOnFocus(WidgetTester tester) {
  final accent = CourierColors.standard.accent;
  final lit = <Rect>[];
  for (final element
      in find
          .byWidgetPredicate(
            (widget) =>
                widget is CustomPaint &&
                widget.foregroundPainter.runtimeType.toString() ==
                    '_FocusRingPainter',
          )
          .evaluate()) {
    final box = element.renderObject! as RenderBox;
    final painter = (element.widget as CustomPaint).foregroundPainter!;
    void draw(Canvas canvas) => painter.paint(canvas, box.size);
    for (final pattern in [
      paints
        ..rrect(color: accent, strokeWidth: 2.5, style: PaintingStyle.stroke),
      paints
        ..circle(color: accent, strokeWidth: 2.5, style: PaintingStyle.stroke),
    ]) {
      try {
        expect(draw, pattern);
        lit.add(box.localToGlobal(Offset.zero) & box.size);
        break;
      } on TestFailure {
        continue;
      }
    }
  }
  expect(lit, hasLength(1), reason: 'one ring on screen');
  expect(
    lit.single.contains(FocusManager.instance.primaryFocus!.rect.center),
    isTrue,
    reason: 'the ring is round the focus',
  );
}

Future<Widget> _app(Locale locale, {int count = 3}) async {
  final language = LocaleController(SharedPreferencesAsync(), initial: locale);
  return CourierBotApp(
    progression: await _progression(count: count),
    language: language,
  );
}

Future<ProgressionController> _progression({required int count}) =>
    ProgressionController.create(
      catalog: LevelCatalog([for (var i = 1; i <= count; i++) _level(i)]),
      repository: _NoProgress(),
    );

LevelDefinition _level(int number) => LevelDefinition(
  schemaVersion: 2,
  id: 'keys-${'$number'.padLeft(3, '0')}',
  packId: 'test',
  title: 'Level $number',
  instruction: 'Deliver the parcel.',
  width: 3,
  height: 1,
  robotStart: const GridPosition(0, 0),
  robotDirection: Direction.east,
  parcelPosition: const GridPosition(1, 0),
  dockPosition: const GridPosition(2, 0),
  walls: const {},
  allowedCommands: const {RobotCommand.forward, RobotCommand.action},
  instructionLimit: 5,
  procedureSlots: 0,
  parCommands: 5,
  demo: number == 1
      ? const [RobotCommand.action, RobotCommand.forward, RobotCommand.action]
      : const [],
);

class _NoProgress implements ProgressRepository {
  @override
  Future<ProgressState> load() async => ProgressState.empty();

  @override
  Future<void> save(ProgressState progress) async {}
}

/// What the GitHub Pages deploy passes as COURIER_CONTACT_URL.
const _issues = 'https://github.com/example/courier-bot/issues';
