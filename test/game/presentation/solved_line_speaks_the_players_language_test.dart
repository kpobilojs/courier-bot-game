import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// The line under "Delivery complete" was the one sentence on the game screen
/// that never went through the translations: "13 commands — the shortest there
/// is." in all thirteen languages. In Urdu it was worse than untranslated. A
/// left-to-right sentence in a right-to-left paragraph is laid out in pieces,
/// and the player read ".commands — the shortest there is 13".
///
/// It is a count, so it is a plural: English has two forms, Russian four and
/// Arabic six, and the words around the number change with it.
LevelDefinition _level() {
  return LevelDefinition(
    schemaVersion: 2,
    id: 'solved-line-test',
    packId: 'test',
    title: 'Solved line test',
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
}

void main() {
  group('the plural form fits the count', () {
    // Written out rather than derived: the point is what a reader sees, and
    // the only way to know a form is right is to have read it.
    const expected = <String, Map<int, String>>{
      'en': {
        1: '1 command — the shortest there is.',
        2: '2 commands — the shortest there is.',
        5: '5 commands — the shortest there is.',
      },
      // One, few, many -- and the ones that catch a rule written as "n == 1":
      // 21 is singular again, 11 and 12 are not.
      'ru': {
        1: '1 команда — короче не бывает.',
        2: '2 команды — короче не бывает.',
        5: '5 команд — короче не бывает.',
        11: '11 команд — короче не бывает.',
        12: '12 команд — короче не бывает.',
        21: '21 команда — короче не бывает.',
        22: '22 команды — короче не бывает.',
      },
      'de': {
        1: '1 Befehl — kürzer geht es nicht.',
        2: '2 Befehle — kürzer geht es nicht.',
        5: '5 Befehle — kürzer geht es nicht.',
      },
      // One and two are said in words; three to ten take the plural, eleven
      // to ninety-nine the singular accusative, a hundred the singular.
      'ar': {
        1: 'أمر واحد — أقصر ما يمكن.',
        2: 'أمران — أقصر ما يمكن.',
        5: '5 أوامر — أقصر ما يمكن.',
        11: '11 أمرًا — أقصر ما يمكن.',
        100: '100 أمر — أقصر ما يمكن.',
      },
      'ur': {
        1: '1 کمانڈ — اس سے مختصر ممکن نہیں۔',
        2: '2 کمانڈز — اس سے مختصر ممکن نہیں۔',
        5: '5 کمانڈز — اس سے مختصر ممکن نہیں۔',
      },
      // One form for every number, and still a plural in the ARB.
      'ja': {
        1: '命令1個。これより短くはできません。',
        2: '命令2個。これより短くはできません。',
        5: '命令5個。これより短くはできません。',
      },
    };

    for (final MapEntry(key: code, value: forms) in expected.entries) {
      test(code, () async {
        final text = await AppLocalizations.delegate.load(Locale(code));
        for (final MapEntry(key: count, value: line) in forms.entries) {
          expect(text.completionShortest(count), line);
        }
      });
    }

    test('and the screen reader hears the same number of commands', () async {
      final english = await AppLocalizations.delegate.load(const Locale('en'));
      expect(
        english.deliveryCompleteSemantics(1),
        'Delivery complete. 1 command, which is the shortest possible.',
      );
      final russian = await AppLocalizations.delegate.load(const Locale('ru'));
      expect(
        russian.deliveryCompleteSemantics(3),
        'Доставлено. 3 команды — это самая короткая программа.',
      );
    });
  });

  test('no language is left reading the English', () async {
    final english = await AppLocalizations.delegate.load(const Locale('en'));
    for (final locale in AppLocalizations.supportedLocales) {
      if (locale.languageCode == 'en') {
        continue;
      }
      final text = await AppLocalizations.delegate.load(locale);
      for (final count in const [1, 2, 5, 13]) {
        expect(
          text.completionShortest(count),
          isNot(english.completionShortest(count)),
          reason: '${locale.languageCode} shows the English for $count',
        );
      }
    }
  });

  group('on the game screen', () {
    Future<AppLocalizations> solve(WidgetTester tester, Locale locale) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: CourierTheme.build(),
          builder: CourierTheme.surface(),
          home: GameScreen(
            level: _level(),
            levelNumber: 1,
            levelCount: 9,
            onCompleted: (_) async {},
          ),
        ),
      );
      await tester.pump();

      final text = await AppLocalizations.delegate.load(locale);
      for (final command in [
        text.commandAction,
        text.commandForward,
        text.commandForward,
        text.commandAction,
      ]) {
        final key = find.text(command).last;
        await tester.ensureVisible(key);
        await tester.pump();
        await tester.tap(key);
        await tester.pump();
      }
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byTooltip(text.stepForward));
        await tester.pump(const Duration(milliseconds: 400));
      }
      await tester.pumpAndSettle();
      return text;
    }

    testWidgets('the solved panel says it in Russian', (tester) async {
      final text = await solve(tester, const Locale('ru'));

      expect(find.text(text.deliveryComplete), findsOneWidget);
      expect(find.text('4 команды — короче не бывает.'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label ==
                  'Доставлено. 4 команды — это самая короткая программа.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a program row is announced in the reader\'s language', (
      tester,
    ) async {
      // It was "ОСНОВНАЯ program, 4 of 6 slots used": the row's short label
      // dropped into an English sentence.
      await solve(tester, const Locale('ru'));

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label == 'Основная: занято 4 из 6 ячеек',
        ),
        findsOneWidget,
      );
    });

    /// Where the character at [index] is drawn, from the left of its line.
    double xAt(RenderParagraph paragraph, int index) {
      final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: index, extentOffset: index + 1),
      );
      expect(boxes, isNotEmpty, reason: 'no glyph at $index');
      return boxes.first.left;
    }

    for (final locale in const [Locale('ur'), Locale('ar')]) {
      testWidgets('${locale.languageCode}: the line reads from the right, '
          'count first', (tester) async {
        final text = await solve(tester, locale);
        final line = text.completionShortest(4);
        final shown = find.text(line);
        expect(shown, findsOneWidget, reason: 'the line is not in the panel');

        final paragraph = tester.renderObject<RenderParagraph>(shown);
        expect(
          Directionality.of(tester.element(shown)),
          TextDirection.rtl,
          reason: 'measured in the direction the player reads',
        );

        // What was broken is the order, not the words: an English sentence in
        // a right-to-left paragraph put its first word at the far left and
        // its last beside the number. So: the number at the right edge, the
        // word after it next to it, and the sentence ending at the left.
        final number = line.indexOf('4');
        final letters = RegExp(r'[^\s\d—.۔]');
        final firstWord = line.indexOf(letters, number + 1);
        final lastLetter = line.lastIndexOf(letters);

        expect(
          xAt(paragraph, number),
          greaterThan(xAt(paragraph, firstWord)),
          reason: 'the count starts the sentence, so it sits at the right',
        );
        expect(
          xAt(paragraph, firstWord),
          greaterThan(xAt(paragraph, lastLetter)),
          reason:
              'the words after the count run right to left; the English '
              'came out as ".commands — the shortest there is 4"',
        );

        // And a count of more than one digit stays one number, read left to
        // right inside the right-to-left sentence: 13, not 31.
        final thirteen = text.completionShortest(13);
        final painter = TextPainter(
          text: TextSpan(text: thirteen, style: const TextStyle(fontSize: 14)),
          textDirection: TextDirection.rtl,
        )..layout();
        addTearDown(painter.dispose);
        double x(int index) => painter
            .getBoxesForSelection(
              TextSelection(baseOffset: index, extentOffset: index + 1),
            )
            .first
            .left;
        final one = thirteen.indexOf('13');
        expect(x(one), lessThan(x(one + 1)), reason: thirteen);
        expect(
          x(one + 1),
          greaterThan(x(thirteen.indexOf(letters, one + 2))),
          reason: 'the whole number still starts the sentence: $thirteen',
        );
      });
    }
  });
}
