import 'dart:async';
import 'dart:io';

import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:courier_bot/game/presentation/coach_arrow.dart';
import 'package:courier_bot/game/presentation/game_arrangement.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/game/presentation/screen_layout.dart';
import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:courier_bot/l10n/labels.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:courier_bot/review/review_invitation.dart';
import 'package:courier_bot/theme/courier_colors.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:courier_bot/theme/focus_ring.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// A level played with the keyboard alone (D-069).
///
/// The Chrome extension is only ever a desktop tab (D-025), so a keyboard is
/// always there. Every control is a Tab stop in reading order, in both of
/// D-070's arrangements and mirrored in Arabic; the game's own keys do what
/// their controls do, and nothing where those controls are greyed -- which in
/// the guided first level is every key but the one the arrow points at
/// (D-066).
void main() {
  late AppLocalizations text;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  Future<GlobalKey<NavigatorState>> open(
    WidgetTester tester,
    LevelDefinition level, {
    Size window = const Size(1280, 800),
    Locale locale = const Locale('en'),
    bool showDemo = false,
    Map<ShortcutActivator, Intent>? shortcuts,
    int levelNumber = 1,
    int levelCount = 1,
    VoidCallback? onNext,
    Future<void> Function(int commands)? onCompleted,
    ReviewInvitation? reviewInvitation,
  }) async {
    tester.view.physicalSize = window;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    text = lookupAppLocalizations(locale);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        shortcuts: shortcuts,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: const Scaffold(body: Center(child: Text('the level list'))),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          level: level,
          levelNumber: levelNumber,
          levelCount: levelCount,
          showDemo: showDemo,
          onCompleted: onCompleted ?? (_) async {},
          onNext: onNext,
          reviewInvitation: reviewInvitation,
        ),
      ),
    );
    // Not pumpAndSettle: the coach arrow bounces for as long as it points.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return navigator;
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pump();
    // Focus changes are applied in a microtask after the frame, and a key
    // handed on by the screen needs one more frame to be drawn with its ring.
    await tester.pump();
  }

  String used(WidgetTester tester, ProgramSection section) {
    // The row is announced as "Main: 3 of 6 slots used" in the screen's
    // language (`programSlotsUsed`), under the section's full name.
    final strip = tester.widget<Semantics>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            (widget.properties.label ?? '').startsWith(
              '${text.section(section)}: ',
            ),
      ),
    );
    return RegExp(r'(\d+) of (\d+)').firstMatch(strip.properties.label!)![0]!;
  }

  BoardArrangement arrangement(WidgetTester tester) => tester
      .renderObject<RenderGameArrangement>(find.byType(GameArrangement))
      .arrangement;

  /// What the keyboard is on, by name: the smallest named control whose box
  /// holds the middle of the focused node.
  String focused(WidgetTester tester, LevelDefinition level) {
    final node = FocusManager.instance.primaryFocus!;
    final centre = node.rect.center;
    final candidates = <String, Finder>{
      'back': find.byIcon(Icons.arrow_back),
      'hint': find.ancestor(
        of: find.text(text.hint),
        matching: find.byType(InkWell),
      ),
      for (final command in level.allowedCommands) ...{
        text.command(command): find.ancestor(
          of: find.text(text.command(command)),
          matching: find.byType(InkWell),
        ),
        'slot ${text.command(command)}': find.byTooltip(text.command(command)),
      },
      'step back': find.byTooltip(text.stepBack),
      'step forward': find.byTooltip(text.stepForward),
      'speed': find.ancestor(
        of: find.byIcon(Icons.speed),
        matching: find.byType(InkWell),
      ),
      'clear': find.byIcon(Icons.backspace_outlined),
      'MAIN': find.ancestor(
        of: find.text(text.sectionMainShort),
        matching: find.byType(FocusableActionDetector),
      ),
      'P1': find.ancestor(
        of: find.text('P1'),
        matching: find.byType(FocusableActionDetector),
      ),
      for (final label in [
        text.run,
        text.resume,
        text.runAgain,
        text.stop,
        text.next,
        text.done,
        text.reviewInviteDismiss,
        text.reviewInviteRate,
      ])
        label: find.ancestor(
          of: find.text(label),
          matching: find.byType(InkWell),
        ),
    };
    String? best;
    var bestArea = double.infinity;
    candidates.forEach((name, finder) {
      for (final element in finder.evaluate()) {
        final box = element.renderObject! as RenderBox;
        if (!box.attached) continue;
        final rect = box.localToGlobal(Offset.zero) & box.size;
        final area = rect.width * rect.height;
        if (rect.contains(centre) && area < bestArea) {
          best = name;
          bestArea = area;
        }
      }
    });
    return best ?? 'nothing (${node.debugLabel})';
  }

  /// Every Tab stop once, from the top, in the order Tab reaches them.
  Future<List<String>> tabRound(
    WidgetTester tester,
    LevelDefinition level,
  ) async {
    final names = <String>[];
    final rects = <Rect>[];
    for (var i = 0; i < 40; i++) {
      await press(tester, LogicalKeyboardKey.tab);
      final rect = FocusManager.instance.primaryFocus!.rect;
      if (rects.isNotEmpty && rect == rects.first) {
        return names;
      }
      rects.add(rect);
      names.add(focused(tester, level));
    }
    fail('Tab never came back round: $names');
  }

  /// The box of every ring that is drawn.
  List<Rect> litRings() {
    final accent = CourierColors.standard.accent;
    final rings = find.byWidgetPredicate(
      (widget) =>
          widget is CustomPaint &&
          widget.foregroundPainter.runtimeType.toString() ==
              '_FocusRingPainter',
    );
    return [
      for (final element in rings.evaluate())
        if (element.renderObject! case final RenderBox box
            when box.attached && box.hasSize && _paintsRing(element, accent))
          box.localToGlobal(Offset.zero) & box.size,
    ];
  }

  /// The outer edge of every ring that is drawn: its line, not its control.
  List<Rect> ringLines() => [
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
          when box.attached &&
              box.hasSize &&
              _paintsRing(element, CourierColors.standard.accent))
        _ringLine(
          element.findAncestorWidgetOfExactType<CourierFocusRing>()!,
          box.localToGlobal(Offset.zero) & box.size,
        ),
  ];

  /// Whether the focus ring is drawn round the focused control, and nowhere
  /// else.
  void expectRingOnFocus(WidgetTester tester) {
    final lit = litRings();
    expect(lit, hasLength(1), reason: 'one ring on screen');
    final centre = FocusManager.instance.primaryFocus!.rect.center;
    expect(lit.single.contains(centre), isTrue, reason: 'round the focus');
  }

  final guided = _catalogue('starter-001');

  testWidgets('the guided first level by the game keys, beside the board', (
    tester,
  ) async {
    expect(guided.demo, isNotEmpty);
    await open(tester, guided, showDemo: true);
    expect(arrangement(tester), BoardArrangement.horizontal);
    final limit = guided.instructionLimit;

    // Run is not live on an empty program, and R does not pretend it is.
    await press(tester, LogicalKeyboardKey.keyR);
    expect(used(tester, ProgramSection.main), '0 of $limit');

    for (final (step, asked) in guided.demo.indexed) {
      // Every other command's key is greyed, and so is its arrow key.
      for (final other in guided.allowedCommands.where((c) => c != asked)) {
        await press(tester, _keyFor(other));
        expect(
          used(tester, ProgramSection.main),
          '$step of $limit',
          reason: '${other.name} is not what step ${step + 1} asks for',
        );
      }
      // And R is not a way round the lesson either: Run is live from the
      // first command, as it is on the pad, and pressing it ends the lesson
      // -- so it is pressed only at the end, below.
      await press(tester, _keyFor(asked));
      expect(used(tester, ProgramSection.main), '${step + 1} of $limit');
      final pointing = find.byWidgetPredicate(
        (widget) => widget is CoachArrow && widget.pointing,
      );
      expect(pointing, findsOneWidget);
    }

    // The row is full; the arrow is on Run.
    await press(tester, _keyFor(guided.demo.first));
    expect(used(tester, ProgramSection.main), '$limit of $limit');
    expect(
      find.descendant(
        of: find.byWidgetPredicate((w) => w is CoachArrow && w.pointing),
        matching: find.text(text.run),
      ),
      findsOneWidget,
    );

    await press(tester, LogicalKeyboardKey.keyR);
    expect(find.text(text.stop), findsOneWidget, reason: 'R ran it');
    expect(
      find.byWidgetPredicate((w) => w is CoachArrow && w.pointing),
      findsNothing,
      reason: 'and running ended the lesson',
    );

    await tester.pump(const Duration(seconds: 10));
    expect(find.text(text.done), findsOneWidget, reason: 'delivered');

    // R never presses Done or Next: a key held through a delivery must not
    // walk the player out of the level.
    await press(tester, LogicalKeyboardKey.keyR);
    expect(find.byType(GameScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the guided first level by Tab and Enter, one key at a time', (
    tester,
  ) async {
    await open(tester, guided, showDemo: true);
    final asked = text.command(guided.demo.first);

    // The one live key is the only command key Tab reaches, and Run and Clear
    // are not stops while there is nothing to run or clear.
    expect(await tabRound(tester, guided), ['back', asked, 'speed']);

    // From the top, onto the asked key.
    while (focused(tester, guided) != asked) {
      await press(tester, LogicalKeyboardKey.tab);
    }
    expectRingOnFocus(tester);

    for (final (step, command) in guided.demo.indexed) {
      expect(
        focused(tester, guided),
        text.command(command),
        reason: 'the keyboard follows the arrow to step ${step + 1}',
      );
      await press(
        tester,
        step.isEven ? LogicalKeyboardKey.enter : LogicalKeyboardKey.space,
      );
      expect(
        used(tester, ProgramSection.main),
        '${step + 1} of ${guided.instructionLimit}',
      );
    }
    // Every key has gone grey under the keyboard, and it has been handed to
    // Run, which is where the arrow is.
    expect(focused(tester, guided), text.run);
    expectRingOnFocus(tester);

    await press(tester, LogicalKeyboardKey.enter);
    expect(find.text(text.stop), findsOneWidget);
    expect(focused(tester, guided), text.stop, reason: 'the same key');
    await tester.pump(const Duration(seconds: 10));
    expect(focused(tester, guided), text.done, reason: 'still the same key');
  });

  for (final (window, locale, expected) in const [
    (Size(1280, 800), Locale('en'), BoardArrangement.horizontal),
    (Size(1280, 800), Locale('ar'), BoardArrangement.horizontal),
    (Size(390, 844), Locale('en'), BoardArrangement.vertical),
    (Size(390, 844), Locale('ar'), BoardArrangement.vertical),
  ]) {
    testWidgets(
      'Tab reads the screen in order, ${expected.name}, ${locale.languageCode}',
      (tester) async {
        final level = _twoRows();
        await open(tester, level, window: window, locale: locale);
        expect(arrangement(tester), expected);
        final rtl =
            Directionality.of(tester.element(find.byType(GameScreen))) ==
            TextDirection.rtl;
        expect(rtl, locale.languageCode == 'ar');

        // Something in each row, so its filled slots are stops, and a step
        // taken so both step keys are live.
        await press(tester, LogicalKeyboardKey.arrowUp);
        await press(tester, LogicalKeyboardKey.arrowLeft);
        await press(tester, LogicalKeyboardKey.period);

        final forward = text.command(RobotCommand.forward);
        final left = text.command(RobotCommand.left);
        expect(await tabRound(tester, level), [
          'back',
          'hint',
          'MAIN',
          'slot $forward',
          'slot $left',
          'P1',
          for (final command in level.allowedCommands) text.command(command),
          'step back',
          'step forward',
          'speed',
          'clear',
          text.resume,
        ]);

        // Reading order, whichever way the language reads: down the column,
        // and along each row from its start. From the back arrow, where the
        // round above left the keyboard, to the blue key.
        expect(focused(tester, level), 'back');
        final header = tester.getRect(find.byType(AppBar));
        final stops = <Rect>[FocusManager.instance.primaryFocus!.rect];
        for (var i = 0; i < 15; i++) {
          await press(tester, LogicalKeyboardKey.tab);
          final rect = FocusManager.instance.primaryFocus!.rect;
          stops.add(rect);
          expect(
            rect.center.dx,
            inInclusiveRange(header.left, header.right),
            reason: 'every stop is in the column, never on the board',
          );
          expectRingOnFocus(tester);
        }
        for (var i = 1; i < stops.length; i++) {
          final before = stops[i - 1];
          final after = stops[i];
          // A program row, and the first of its own slots inside it.
          if (before.intersect(after) == after) {
            continue;
          }
          final sameRow = (after.center.dy - before.center.dy).abs() < 12;
          if (sameRow) {
            expect(
              rtl
                  ? after.center.dx < before.center.dx
                  : after.center.dx > before.center.dx,
              isTrue,
              reason: 'stop $i runs against the reading direction',
            );
          } else {
            expect(
              after.top,
              greaterThanOrEqualTo(before.top),
              reason: 'stop $i goes back up the column',
            );
          }
        }

        // Shift+Tab walks it backwards.
        await press(tester, LogicalKeyboardKey.tab); // onto `back` again
        expect(focused(tester, level), 'back');
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await press(tester, LogicalKeyboardKey.tab);
        await press(tester, LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pump();
        expect(focused(tester, level), 'clear');
      },
    );
  }

  testWidgets('the game keys do what their controls do, and no more', (
    tester,
  ) async {
    final level = _twoRows();
    final navigator = await open(tester, level);
    final main = level.instructionLimit;
    final p1 = level.procedureSlots;

    await press(tester, LogicalKeyboardKey.digit1);
    await press(tester, LogicalKeyboardKey.arrowRight);
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(used(tester, ProgramSection.main), '3 of $main');
    expect(find.byTooltip(text.command(RobotCommand.procedure1)), findsOne);
    expect(find.byTooltip(text.command(RobotCommand.right)), findsOne);
    expect(find.byTooltip(text.command(RobotCommand.action)), findsOne);

    // Backspace takes the last one off, not all of them.
    await press(tester, LogicalKeyboardKey.backspace);
    expect(used(tester, ProgramSection.main), '2 of $main');
    expect(find.byTooltip(text.command(RobotCommand.action)), findsNothing);
    await press(tester, LogicalKeyboardKey.delete);
    expect(used(tester, ProgramSection.main), '1 of $main');

    // P1 selected from the keyboard: the pad writes there now, and Call P1 is
    // greyed there, so its key does nothing.
    while (focused(tester, level) != 'P1') {
      await press(tester, LogicalKeyboardKey.tab);
    }
    await press(tester, LogicalKeyboardKey.enter);
    await press(tester, LogicalKeyboardKey.digit1);
    expect(used(tester, ProgramSection.procedure1), '0 of $p1');
    await press(tester, LogicalKeyboardKey.arrowUp);
    await press(tester, LogicalKeyboardKey.arrowUp);
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(used(tester, ProgramSection.procedure1), '$p1 of $p1');
    // Full: the pad is greyed, and so are the keys.
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(used(tester, ProgramSection.procedure1), '$p1 of $p1');

    // Running, nothing edits and nothing steps; R stops it.
    await press(tester, LogicalKeyboardKey.keyR);
    expect(find.text(text.stop), findsOneWidget);
    await press(tester, LogicalKeyboardKey.backspace);
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(used(tester, ProgramSection.procedure1), '$p1 of $p1');
    await press(tester, LogicalKeyboardKey.keyR);
    expect(find.text(text.stop), findsNothing);
    expect(find.text(text.resume), findsOneWidget);

    // Stepping back and forward, from where it stopped.
    // The stepper's count, between its two keys.
    final position = find.descendant(
      of: find
          .ancestor(
            of: find.byTooltip(text.stepBack),
            matching: find.byType(Row),
          )
          .first,
      matching: find.textContaining(RegExp(r'^\d+/\d+$')),
    );
    final stoppedAt = tester.widget<Text>(position).data!;
    await press(tester, LogicalKeyboardKey.comma);
    final back = tester.widget<Text>(position).data!;
    expect(
      int.parse(back.split('/').first),
      int.parse(stoppedAt.split('/').first) - 1,
    );
    await press(tester, LogicalKeyboardKey.period);
    expect(tester.widget<Text>(position).data, stoppedAt);

    // Escape is the back arrow.
    await press(tester, LogicalKeyboardKey.escape);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GameScreen), findsNothing);
    expect(find.text('the level list'), findsOneWidget);
    expect(navigator.currentState!.canPop(), isFalse);
  });

  testWidgets('a click shows no ring; the next Tab does', (tester) async {
    final level = _twoRows();
    await open(tester, level);
    final forward = text.command(RobotCommand.forward);

    await tester.tap(find.text(forward));
    await tester.pump();
    expect(used(tester, ProgramSection.main), '1 of ${level.instructionLimit}');
    expect(litRings(), isEmpty);

    await press(tester, LogicalKeyboardKey.tab);
    expectRingOnFocus(tester);
  });

  Future<void> tabTo(
    WidgetTester tester,
    LevelDefinition level,
    String name,
  ) async {
    for (var i = 0; i < 40; i++) {
      if (focused(tester, level) == name) {
        return;
      }
      await press(tester, LogicalKeyboardKey.tab);
    }
    fail('Tab never reached $name');
  }

  testWidgets('Enter as a browser sends it presses a row, a key and Run', (
    tester,
  ) async {
    // The Chrome extension runs in a browser, where Flutter sends Enter as
    // ButtonActivateIntent rather than the ActivateIntent these tests get on
    // the VM, and the arrows as scrolling. A control that answers only the
    // first does nothing there.
    final level = _twoRows();
    await open(tester, level, shortcuts: _browserShortcuts());
    final main = level.instructionLimit;

    await tabTo(tester, level, text.command(RobotCommand.forward));
    await press(tester, LogicalKeyboardKey.enter);
    expect(used(tester, ProgramSection.main), '1 of $main');

    await tabTo(tester, level, 'P1');
    await press(tester, LogicalKeyboardKey.enter);
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(
      used(tester, ProgramSection.procedure1),
      '1 of ${level.procedureSlots}',
      reason: 'Enter selected P1, and the arrow added to it, not scrolled',
    );

    await tabTo(tester, level, 'MAIN');
    await press(tester, LogicalKeyboardKey.numpadEnter);
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(used(tester, ProgramSection.main), '2 of $main');

    await tabTo(tester, level, text.run);
    await press(tester, LogicalKeyboardKey.enter);
    expect(find.text(text.stop), findsOneWidget);
    await press(tester, LogicalKeyboardKey.enter);
    expect(find.text(text.resume), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('R held down runs the program once', (tester) async {
    final level = _twoRows();
    await open(tester, level);
    await press(tester, LogicalKeyboardKey.arrowUp);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyR);
    await tester.pump();
    expect(find.text(text.stop), findsOneWidget);
    // Held past the platform's repeat delay.
    for (var i = 1; i <= 3; i++) {
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.keyR);
      await tester.pump();
      expect(find.text(text.stop), findsOneWidget, reason: 'repeat $i');
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyR);
    await tester.pump();
    expect(find.text(text.stop), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  for (final answer in ['dismiss', 'rate']) {
    testWidgets('the invitation answered by Enter leaves the keyboard on '
        'Next ($answer)', (tester) async {
      final opened = <Uri>[];
      final invitation = (await ReviewInvitation.load(
        SharedPreferencesAsync(),
        url: 'https://chromewebstore.google.com/detail/courier-bot/abc',
        open: (uri) async {
          opened.add(uri);
          return true;
        },
      ))!;
      var next = 0;
      final level = _short();
      await open(
        tester,
        level,
        levelNumber: 29,
        levelCount: 50,
        onNext: () => next += 1,
        reviewInvitation: invitation,
      );
      for (final command in _shortSolution) {
        await press(tester, _keyFor(command));
      }
      await press(tester, LogicalKeyboardKey.keyR);
      await tester.pump(const Duration(seconds: 10));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final key = answer == 'rate'
          ? text.reviewInviteRate
          : text.reviewInviteDismiss;
      expect(find.text(key), findsOneWidget, reason: 'invited');

      await tabTo(tester, level, key);
      expectRingOnFocus(tester);
      await press(tester, LogicalKeyboardKey.enter);
      expect(find.text(key), findsNothing, reason: 'put away');
      expect(opened, hasLength(answer == 'rate' ? 1 : 0));
      // Not back up at the header's arrow, where the next Enter would leave
      // the level.
      expect(focused(tester, level), text.next);
      expectRingOnFocus(tester);
      await press(tester, LogicalKeyboardKey.enter);
      expect(next, 1);
    });
  }

  for (final tabbedAway in [false, true]) {
    testWidgets('a delivery slow to save gives the blue key the keyboard back'
        '${tabbedAway ? ', unless the player moved it' : ''}', (tester) async {
      final saving = Completer<void>();
      final level = _short();
      await open(tester, level, onCompleted: (_) => saving.future);
      for (final command in _shortSolution) {
        await press(tester, _keyFor(command));
      }
      await tabTo(tester, level, text.run);
      await press(tester, LogicalKeyboardKey.enter);
      expect(focused(tester, level), text.stop);
      await tester.pump(const Duration(seconds: 10));
      await tester.pump();

      // Done is greyed while the save is in flight, so it cannot keep the
      // keyboard meanwhile.
      expect(find.text(text.done), findsOneWidget);
      expect(focused(tester, level), isNot(text.done));
      if (tabbedAway) {
        await press(tester, LogicalKeyboardKey.tab);
      }
      final meanwhile = FocusManager.instance.primaryFocus;

      saving.complete();
      await tester.pump();
      await tester.pump();
      await tester.pump();
      if (tabbedAway) {
        expect(FocusManager.instance.primaryFocus, meanwhile);
      } else {
        expect(focused(tester, level), text.done);
        expectRingOnFocus(tester);
      }
    });
  }

  testWidgets('the ring is the only mark on the slot editor\'s Delete', (
    tester,
  ) async {
    final level = _twoRows();
    await open(tester, level);
    await press(tester, LogicalKeyboardKey.arrowUp);
    final forward = text.command(RobotCommand.forward);
    await tabTo(tester, level, 'slot $forward');
    await press(tester, LogicalKeyboardKey.enter);
    await tester.pump(const Duration(seconds: 1));

    final delete = find.ancestor(
      of: find.text(text.deleteThisCommand),
      matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
    );
    for (var i = 0; i < 20; i++) {
      final box = tester.getRect(delete);
      if (box.contains(FocusManager.instance.primaryFocus!.rect.center)) {
        break;
      }
      await press(tester, LogicalKeyboardKey.tab);
    }
    expect(
      tester
          .getRect(delete)
          .contains(FocusManager.instance.primaryFocus!.rect.center),
      isTrue,
    );
    expectRingOnFocus(tester);
    // Material's focus wash would fill the button red inside the ring, and a
    // focus colour left unsaid falls back to the theme's grey one; the press
    // and the hover still answer.
    final overlay = tester.widget<OutlinedButton>(delete).style!.overlayColor!;
    expect(overlay.resolve({WidgetState.focused}), Colors.transparent);
    expect(
      overlay.resolve({WidgetState.focused, WidgetState.pressed}),
      isNotNull,
    );
    expect(overlay.resolve({WidgetState.hovered}), isNotNull);
  });

  testWidgets("Tab shows the whole ring on a key at the console's edge", (
    tester,
  ) async {
    // A short window, where the pad is scrolled to reach it and each key Tab
    // brings into view lands against the bottom of the scrolling part.
    final level = _twoRows();
    await open(tester, level, window: const Size(360, 640));
    final scroller = tester.getRect(
      find.ancestor(
        of: find.text(text.command(RobotCommand.forward)),
        matching: find.byType(SingleChildScrollView),
      ),
    );
    var inside = 0;
    for (final _ in await tabRound(tester, level)) {
      await press(tester, LogicalKeyboardKey.tab);
      final focus = FocusManager.instance.primaryFocus!.rect;
      if (!scroller.contains(focus.center)) {
        continue;
      }
      inside += 1;
      final ring = ringLines().single;
      expect(
        ring.top >= scroller.top && ring.bottom <= scroller.bottom,
        isTrue,
        reason: 'ring $ring cut by the edges of $scroller',
      );
    }
    expect(inside, greaterThanOrEqualTo(level.allowedCommands.length));
  });
}

/// Where a ring's line ends, from the control's box it is drawn round.
Rect _ringLine(CourierFocusRing ring, Rect box) {
  const stroke = CourierFocusRing.stroke;
  return switch (ring.shape) {
    CourierFocusShape.rounded => box.inflate(ring.outset + stroke),
    CourierFocusShape.circle => Rect.fromCircle(
      center: box.center,
      radius:
          (ring.circleRadius ??
              box.longestSide / 2 + ring.outset + stroke / 2) +
          stroke / 2,
    ),
  };
}

/// Flutter's keys in a browser, which is where the Chrome extension runs:
/// Enter is ButtonActivateIntent there, not ActivateIntent, and the arrows
/// scroll.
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
  for (final (key, direction) in const [
    (LogicalKeyboardKey.arrowUp, AxisDirection.up),
    (LogicalKeyboardKey.arrowDown, AxisDirection.down),
    (LogicalKeyboardKey.arrowLeft, AxisDirection.left),
    (LogicalKeyboardKey.arrowRight, AxisDirection.right),
  ])
    SingleActivator(key): ScrollIntent(direction: direction),
};

/// The arrow for a command, and `1` for Call P1.
LogicalKeyboardKey _keyFor(RobotCommand command) => switch (command) {
  RobotCommand.forward => LogicalKeyboardKey.arrowUp,
  RobotCommand.left => LogicalKeyboardKey.arrowLeft,
  RobotCommand.right => LogicalKeyboardKey.arrowRight,
  RobotCommand.action => LogicalKeyboardKey.arrowDown,
  RobotCommand.procedure1 => LogicalKeyboardKey.digit1,
};

/// Whether a ring's own painter draws the accent line. Only the painter: the
/// key under it paints layers a recording canvas cannot follow.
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

LevelDefinition _catalogue(String id) => const LevelLoader().decode(
  File(
    LevelCatalog.allPaths.firstWhere((path) => path.endsWith('/$id.json')),
  ).readAsStringSync(),
  sourceName: id,
);

/// Pick up where the robot stands, two forward, drop: delivered in four.
LevelDefinition _short() => LevelDefinition(
  schemaVersion: 2,
  id: 'keyboard-short',
  packId: 'test',
  title: 'Short',
  instruction: 'Deliver the parcel.',
  width: 4,
  height: 3,
  robotStart: const GridPosition(0, 1),
  robotDirection: Direction.east,
  parcelPosition: const GridPosition(0, 1),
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

const _shortSolution = [
  RobotCommand.action,
  RobotCommand.forward,
  RobotCommand.forward,
  RobotCommand.action,
];

/// Five by five, every command, and a procedure row: every kind of control
/// the console has.
LevelDefinition _twoRows() => LevelDefinition(
  schemaVersion: 2,
  id: 'keyboard-test',
  packId: 'test',
  title: 'Keyboard',
  instruction: 'Deliver the parcel.',
  width: 5,
  height: 5,
  robotStart: const GridPosition(0, 0),
  robotDirection: Direction.east,
  parcelPosition: const GridPosition(2, 0),
  dockPosition: const GridPosition(4, 4),
  walls: const {},
  allowedCommands: const {
    RobotCommand.forward,
    RobotCommand.left,
    RobotCommand.right,
    RobotCommand.action,
    RobotCommand.procedure1,
  },
  instructionLimit: 6,
  procedureSlots: 3,
  parCommands: 9,
);
