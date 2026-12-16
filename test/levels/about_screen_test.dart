import 'dart:io';

import 'package:courier_bot/app/app.dart';
import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:courier_bot/l10n/app_localizations_en.dart';
import 'package:courier_bot/l10n/languages.dart';
import 'package:courier_bot/levels/about_screen.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/main.dart' show appVersion;
import 'package:courier_bot/persistence/progress_repository.dart';
import 'package:courier_bot/persistence/progress_state.dart';
import 'package:courier_bot/progression/progression_controller.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:courier_bot/theme/material_surface.dart';
import 'package:courier_bot/theme/script_fonts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// Before this screen a player had no way to reach whoever makes the game, and
/// D-064 leans on exactly that: anonymous counts say where people stop, and
/// only somebody writing in says why.
void main() {
  final en = AppLocalizationsEn();

  // What the GitHub Pages deploy passes as COURIER_CONTACT_URL. The ordinary
  // test run is compiled without it, which is a build with no contact row.
  const issues = 'https://github.com/example/courier-bot/issues';
  final shownIssues = AboutScreen.shownAddress(Uri.parse(issues));

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('the i beside the globe opens the About screen', (tester) async {
    await tester.pumpWidget(await _app());
    await tester.pumpAndSettle();

    final entry = find.bySemanticsLabel(en.about);
    expect(
      tester.getSemantics(entry),
      isSemantics(isButton: true, hasTapAction: true, label: en.about),
    );

    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();

    expect(find.text(en.aboutVersion(appVersion)), findsOneWidget);
    expect(find.text(en.aboutPublisher(AboutScreen.publisher)), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(en.backToList));
    await tester.pumpAndSettle();
    expect(find.text(en.appTagline), findsOneWidget);
  });

  testWidgets('the version shown is the one analytics reports', (tester) async {
    // `appVersion` is held to the pubspec by test/one_version_number_test.dart,
    // so a player quoting this number is quoting the release.
    await tester.pumpWidget(_host(AboutScreen(open: _Opener().call)));
    await tester.pumpAndSettle();

    expect(find.text('Version $appVersion'), findsOneWidget);
  });

  testWidgets('the licences name the bundled faces and their licence', (
    tester,
  ) async {
    // Only the fonts' entry, as main() registers it: the packages' notices are
    // Flutter's to list and not what this screen adds.
    ScriptFonts.resetForTesting();
    LicenseRegistry.reset();
    addTearDown(LicenseRegistry.reset);
    ScriptFonts.registerLicense();

    await tester.pumpWidget(_host(AboutScreen(open: _Opener().call)));
    await tester.pumpAndSettle();

    await tester.tap(find.text(en.aboutLicences));
    await tester.pumpAndSettle();

    expect(find.text('Noto Sans Arabic'), findsOneWidget);
    expect(find.text('Noto Sans SC'), findsOneWidget);

    await tester.tap(find.text('Noto Sans Arabic'));
    await tester.pumpAndSettle();

    expect(find.textContaining('The Noto Project Authors'), findsWidgets);
    // The licence itself comes after the copyright lines, below the fold.
    await tester.scrollUntilVisible(
      find.textContaining('SIL OPEN FONT LICENSE Version 1.1'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.textContaining('SIL OPEN FONT LICENSE Version 1.1'),
      findsOneWidget,
    );
  });

  testWidgets('the links go to the bundled privacy page and the address', (
    tester,
  ) async {
    final opener = _Opener();
    await tester.pumpWidget(
      _host(AboutScreen(open: opener.call, contactUrl: issues)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(en.aboutPrivacy));
    await tester.tap(find.text(en.aboutContact));
    await tester.pump();

    expect(opener.opened, [Uri.parse('legal/privacy.html'), Uri.parse(issues)]);
    expect(find.text(shownIssues), findsOneWidget);
    expect(shownIssues, 'github.com/example/courier-bot/issues');
    // Relative, so the browser takes the copy beside the game: the site's own,
    // or the one packed into the extension, which needs no network.
    expect(opener.opened.first.hasScheme, isFalse);
    expect(File('web/${opener.opened.first.path}').existsSync(), isTrue);

    // The screen and the page it opens name the same publisher, so neither
    // can be changed without the other noticing.
    final page = File('web/legal/privacy.html').readAsStringSync();
    expect(page, contains('published by ${AboutScreen.publisher}'));
  });

  testWidgets('a build that was not given a contact shows no contact row', (
    tester,
  ) async {
    // An address that goes nowhere is worse than none: an empty or non-https
    // COURIER_CONTACT_URL leaves the row out, and the rest stays.
    for (final url in ['', 'http://example.test/issues', 'mailto:a@b.test']) {
      final opener = _Opener();
      await tester.pumpWidget(
        _host(AboutScreen(open: opener.call, contactUrl: url)),
      );
      await tester.pumpAndSettle();

      expect(find.text(en.aboutContact), findsNothing, reason: url);
      expect(find.text(en.aboutPrivacy), findsOneWidget);
      expect(find.text(en.aboutLicences), findsOneWidget);
    }
    expect(AboutScreen.configuredContactUrl, isEmpty);
    expect(const AboutScreen().contact, isNull);
  });

  testWidgets('every control is a labelled button a keyboard can reach', (
    tester,
  ) async {
    final opener = _Opener();
    await tester.pumpWidget(
      _host(AboutScreen(open: opener.call, contactUrl: issues)),
    );
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(
        find.bySemanticsLabel('${en.aboutPrivacy}\n${en.aboutPrivacyCounts}'),
      ),
      isSemantics(
        isButton: true,
        hasTapAction: true,
        hint: en.aboutOpensNewTab,
      ),
    );
    expect(
      tester.getSemantics(
        find.bySemanticsLabel('${en.aboutContact}\n$shownIssues'),
      ),
      isSemantics(
        isButton: true,
        hasTapAction: true,
        hint: en.aboutOpensNewTab,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel(en.aboutLicences)),
      isSemantics(isButton: true, hasTapAction: true),
    );

    // In reading order: back, privacy, questions, licences.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(opener.opened, [AboutScreen.privacyPage, Uri.parse(issues)]);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
  });

  // The publisher's name is Latin inside a right-to-left line. Left to the
  // bidi algorithm, a full stop ending a name like "Inc." sits between a Latin
  // letter and the end of an Arabic paragraph, takes the paragraph's
  // direction, and is drawn at the far left: ".Example Corp, Inc". The check
  // is on where the engine actually puts each character, not on the string, so
  // it holds whatever the name is and whatever way it ends up isolated.
  for (final code in ['ar', 'ur']) {
    testWidgets('in $code the publisher still reads left to right', (
      tester,
    ) async {
      final text = lookupAppLocalizations(Locale(code));
      await tester.pumpWidget(
        _host(AboutScreen(open: _Opener().call), locale: Locale(code)),
      );
      await tester.pumpAndSettle();

      expect(
        Directionality.of(tester.element(find.byType(AboutScreen))),
        TextDirection.rtl,
      );
      _expectPublisherLeftToRight(tester, where: 'the credit line');

      // The line is the page's header and does not wait for the entries, so
      // none are registered: the asset bundle keeps the licence text's future
      // from the test above, which never completes in this one.
      LicenseRegistry.reset();
      addTearDown(LicenseRegistry.reset);
      await tester.tap(find.text(text.aboutLicences));
      await tester.pumpAndSettle();

      expect(find.byType(LicensePage), findsOneWidget);
      _expectPublisherLeftToRight(tester, where: 'the licence page');
    });
  }

  testWidgets('in a right-to-left language the plaque is the mirror image', (
    tester,
  ) async {
    // The back arrow brings its own padding, so the plaque gives it less on
    // its side than on the far one. That side is the start, not the left: on
    // the right, with the left's inset, the arrow stood ten points further in.
    Future<double> arrowInset(Locale locale) async {
      await tester.pumpWidget(
        _host(AboutScreen(open: _Opener().call), locale: locale),
      );
      await tester.pumpAndSettle();
      final arrow = tester.getRect(find.byIcon(Icons.arrow_back));
      final plaque = tester.getRect(
        find
            .ancestor(
              of: find.byIcon(Icons.arrow_back),
              matching: find.byType(CourierMaterialSurface),
            )
            .first,
      );
      return Directionality.of(tester.element(find.byType(AboutScreen))) ==
              TextDirection.rtl
          ? plaque.right - arrow.right
          : arrow.left - plaque.left;
    }

    final left = await arrowInset(const Locale('en'));
    final right = await arrowInset(const Locale('ar'));
    expect(right, left);
  });

  testWidgets('where no link can open, the address is there to copy', (
    tester,
  ) async {
    // Off the web the seam has no way out of the game. A button that does
    // nothing would be worse than none, but the address is still the way in.
    await tester.pumpWidget(_host(const AboutScreen(contactUrl: issues)));
    await tester.pumpAndSettle();

    expect(find.text(en.aboutContact), findsOneWidget);
    expect(find.widgetWithText(SelectableText, shownIssues), findsOneWidget);
    expect(find.text(en.aboutLicences), findsOneWidget);

    // Privacy cannot be opened here either, and still says what is sent: a
    // row that stands still, not a button that does nothing.
    expect(find.text(en.aboutPrivacy), findsOneWidget);
    expect(
      find.widgetWithText(SelectableText, en.aboutPrivacyCounts),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp(en.aboutPrivacy))),
      isSemantics(isButton: false, hasTapAction: false),
    );
    expect(find.byIcon(Icons.open_in_new), findsNothing);
  });

  // The line under Privacy is the game's own statement that it reports (D-071,
  // decision 4), so it has to be there, and be said, in every language the
  // game speaks -- not only in the English a reviewer reads. It is not the
  // store's in-product disclosure with consent before collection, which D-071
  // leaves open.
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets(
      'in ${locale.languageCode} Privacy says the game sends counts',
      (tester) async {
        final text = lookupAppLocalizations(locale);
        final opener = _Opener();
        await tester.pumpWidget(
          _host(AboutScreen(open: opener.call), locale: locale),
        );
        await tester.pumpAndSettle();

        expect(text.aboutPrivacyCounts.trim(), isNotEmpty);
        if (locale.languageCode != 'en') {
          expect(text.aboutPrivacyCounts, isNot(en.aboutPrivacyCounts));
        }

        final line = find.text(text.aboutPrivacyCounts);
        expect(line, findsOneWidget);
        final row = find.bySemanticsLabel(
          '${text.aboutPrivacy}\n${text.aboutPrivacyCounts}',
        );
        expect(
          tester.getSemantics(row),
          isSemantics(
            isButton: true,
            hasTapAction: true,
            hint: text.aboutOpensNewTab,
          ),
        );

        // Directly under the word Privacy, inside the row that opens the page.
        final label = tester.getRect(find.text(text.aboutPrivacy));
        final under = tester.getRect(line);
        expect(under.top, greaterThanOrEqualTo(label.bottom));
        expect(tester.getRect(row).contains(under.center), isTrue);

        await tester.tap(line);
        await tester.pump();
        expect(opener.opened, [AboutScreen.privacyPage]);
      },
    );
  }
}

class _Opener {
  final opened = <Uri>[];

  Future<bool> call(Uri uri) async {
    opened.add(uri);
    return true;
  }
}

Widget _host(Widget home, {Locale? locale}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: locale,
  theme: CourierTheme.build(),
  home: home,
);

/// Every paragraph on screen that shows the publisher draws the name's
/// characters in the order they are written, left to right, the full stop
/// last.
void _expectPublisherLeftToRight(WidgetTester tester, {required String where}) {
  const name = AboutScreen.publisher;
  final paragraphs = tester
      .renderObjectList<RenderParagraph>(find.byType(RichText))
      .where((paragraph) => paragraph.text.toPlainText().contains(name))
      .toList();
  expect(paragraphs, isNotEmpty, reason: 'no "$name" on $where');

  for (final paragraph in paragraphs) {
    final plain = paragraph.text.toPlainText();
    final start = plain.indexOf(name);
    final lefts = [
      for (var i = start; i < start + name.length; i++)
        if (name[i - start] != ' ')
          paragraph
              .getBoxesForSelection(
                TextSelection(baseOffset: i, extentOffset: i + 1),
              )
              .single
              .left,
    ];
    final drawn = [
      for (var i = 0; i < name.length; i++)
        if (name[i] != ' ') name[i],
    ];
    // Sorted by where each character lands, the name must come back as
    // written. Reversed runs and a stray full stop both fail this.
    final order = List<int>.generate(lefts.length, (i) => i)
      ..sort((a, b) => lefts[a].compareTo(lefts[b]));
    expect(
      order.map((i) => drawn[i]).join(),
      drawn.join(),
      reason: 'on $where the name is drawn out of order in "$plain"',
    );
  }
}

Future<Widget> _app() async {
  final progression = await ProgressionController.create(
    catalog: LevelCatalog([_level]),
    repository: _NoProgress(),
    unlockedCount: 1,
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
