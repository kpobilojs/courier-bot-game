import 'dart:io';

import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/game/presentation/program_strip.dart';
import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The label column is 62 points wide. "MAIN" fits it; "ОСНОВНАЯ" did not, and
/// broke after "ОСНОВН" — a word split mid-syllable next to the count it was
/// meant to caption. "PRINCIPAL", in Spanish and Portuguese, is longer still.
void main() {
  for (final locale in [
    const Locale('ru'),
    const Locale('es'),
    const Locale('pt'),
    const Locale('de'),
  ]) {
    testWidgets(
      'the section name stays on one line in ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_screen(_twoSectionLevel(), locale));
        await tester.pumpAndSettle();

        final names = find.descendant(
          of: find.byType(ProgramStrip),
          matching: find.byType(FittedBox),
        );
        expect(names, findsNWidgets(2), reason: 'MAIN and P1 are both named');

        for (final element in names.evaluate()) {
          final box = element.renderObject as RenderBox;
          final text = tester.widget<Text>(
            find.descendant(
              of: find.byWidget(element.widget),
              matching: find.byType(Text),
            ),
          );
          expect(text.maxLines, 1);
          // One line of labelLarge, scaled down at most, never stacked.
          expect(
            box.size.height,
            lessThan(24),
            reason: '${text.data} is taller than a single line',
          );
        }
      },
    );
  }

  testWidgets('a level with one program carries no name at all', (
    tester,
  ) async {
    await tester.pumpWidget(_screen(_oneSectionLevel(), const Locale('ru')));
    await tester.pumpAndSettle();

    expect(find.byType(ProgramStrip), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ProgramStrip),
        matching: find.byType(FittedBox),
      ),
      findsNothing,
      reason: 'nothing to tell this row from, so nothing to name it',
    );
    expect(find.text('ОСНОВНАЯ'), findsNothing);
  });
}

Widget _screen(LevelDefinition level, Locale locale) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: CourierTheme.build(),
    builder: CourierTheme.surface(),
    home: GameScreen(
      level: level,
      levelNumber: 11,
      levelCount: 42,
      onCompleted: (_) async {},
    ),
  );
}

/// Synchronous: real I/O never completes inside testWidgets' fake async.
LevelDefinition _load(String name) {
  const loader = LevelLoader();
  final path = LevelCatalog.allPaths.firstWhere(
    (p) => p.endsWith('$name.json'),
  );
  return loader.decode(File(path).readAsStringSync(), sourceName: name);
}

LevelDefinition _twoSectionLevel() {
  final level = _load('starter-011');
  expect(level.procedureEnabled, isTrue);
  return level;
}

LevelDefinition _oneSectionLevel() {
  final level = _load('starter-001');
  expect(level.procedureEnabled, isFalse);
  return level;
}
