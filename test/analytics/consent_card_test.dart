import 'dart:convert';

import 'package:courier_bot/analytics/analytics.dart';
import 'package:courier_bot/analytics/consent.dart';
import 'package:courier_bot/analytics/consent_card.dart';
import 'package:courier_bot/analytics/http_analytics.dart';
import 'package:courier_bot/analytics/reporting.dart';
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
import 'package:courier_bot/persistence/access_clock.dart';
import 'package:courier_bot/persistence/progress_repository.dart';
import 'package:courier_bot/persistence/progress_state.dart';
import 'package:courier_bot/progression/progression_controller.dart';
import 'package:courier_bot/theme/compact_key.dart';
import 'package:courier_bot/theme/courier_colors.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// The Chrome extension's question before it sends anything, as a player meets
/// it: on the level list, answered there or later on the About screen, by
/// pointer or by keyboard, in either direction of script (D-071).
void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  final en = lookupAppLocalizations(const Locale('en'));

  group('the card', () {
    testWidgets('a build that does not ask shows no card and no counts row', (
      tester,
    ) async {
      _size(tester, const Size(1280, 800));
      await tester.pumpWidget(await _list());
      await tester.pumpAndSettle();

      expect(find.byType(ConsentCard), findsNothing);
      expect(find.text(en.consentTitle), findsNothing);

      await tester.tap(find.bySemanticsLabel(en.about));
      await tester.pumpAndSettle();
      expect(find.text(en.aboutCountsOn), findsNothing);
      expect(find.text(en.aboutCountsOff), findsNothing);
      // The line under Privacy is where it was (D-071, decision 4).
      expect(find.text(en.aboutPrivacyCounts), findsOneWidget);
    });

    testWidgets('it stands between the header and the first level, and says '
        'what is sent, why, and where to read more', (tester) async {
      _size(tester, const Size(1280, 800));
      final opened = <Uri>[];
      final consent = AnalyticsConsent(choice: ConsentChoice.unasked);
      await tester.pumpWidget(
        await _list(consent: consent, open: _recordInto(opened)),
      );
      await tester.pumpAndSettle();

      final card = tester.getRect(find.byType(ConsentCard));
      final header = tester.getRect(find.byType(LinearProgressIndicator));
      final first = tester.getRect(_card(en, 1));
      expect(card.top, greaterThan(header.bottom));
      expect(card.bottom, lessThan(first.top));
      // The level cards' own margins.
      expect(card.left, first.left);
      expect(card.right, first.right);

      expect(find.text(en.consentTitle), findsOneWidget);
      expect(find.text(en.consentBody), findsOneWidget);
      for (final fact in [
        'anonymous counts',
        'started, finished or failed',
        'how many are open',
        'They help find the levels that are unclear',
        'Nothing in them says who you are',
        // The listing's words, and only Allow starts the sending: "until you
        // choose" read as if No thanks would start it too.
        'nothing is sent unless you allow it',
      ]) {
        expect(en.consentBody, contains(fact));
      }
      expect(en.consentBody, isNot(contains('until you choose')));

      final link = find.bySemanticsLabel(en.aboutPrivacy);
      expect(
        tester.getSemantics(link),
        isSemantics(
          isLink: true,
          hasTapAction: true,
          hint: en.aboutOpensNewTab,
        ),
      );
      await tester.tap(link);
      await tester.pump();
      expect(opened, [AboutScreen.privacyPage]);
      expect(consent.value, ConsentChoice.unasked);

      // The two answers are the same key: neither is pushed.
      final allow = find.bySemanticsLabel(en.consentAllow);
      final decline = find.bySemanticsLabel(en.consentDecline);
      for (final answer in [allow, decline]) {
        expect(
          tester.getSemantics(answer),
          isSemantics(isButton: true, hasTapAction: true),
        );
      }
      expect(find.byType(CourierCompactKey), findsNWidgets(2));
      expect(tester.getSize(allow).height, tester.getSize(decline).height);
      expect(tester.getRect(allow).top, tester.getRect(decline).top);
    });

    testWidgets('where no link can open, the card leaves the link out', (
      tester,
    ) async {
      // Off the web, as on the About screen: no button that does nothing. The
      // sentence still says what is sent.
      _size(tester, const Size(390, 844));
      await tester.pumpWidget(
        await _list(consent: AnalyticsConsent(choice: ConsentChoice.unasked)),
      );
      await tester.pumpAndSettle();
      expect(find.text(en.consentBody), findsOneWidget);
      expect(find.bySemanticsLabel(en.aboutPrivacy), findsNothing);
    });

    for (final choice in [ConsentChoice.allowed, ConsentChoice.declined]) {
      testWidgets('once answered (${choice.name}) it is not shown', (
        tester,
      ) async {
        _size(tester, const Size(1280, 800));
        await tester.pumpWidget(
          await _list(consent: AnalyticsConsent(choice: choice)),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ConsentCard), findsNothing);
      });
    }

    for (final (label, answer, expected) in [
      ('Allow', (AppLocalizations t) => t.consentAllow, ConsentChoice.allowed),
      (
        'No thanks',
        (AppLocalizations t) => t.consentDecline,
        ConsentChoice.declined,
      ),
    ]) {
      testWidgets('$label answers, keeps the answer and takes the card away', (
        tester,
      ) async {
        _size(tester, const Size(390, 844));
        final store = ConsentStore(SharedPreferencesAsync());
        final consent = AnalyticsConsent(
          choice: ConsentChoice.unasked,
          store: store,
        );
        await tester.pumpWidget(
          await _list(consent: consent, open: _recordInto([])),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.bySemanticsLabel(answer(en)));
        await tester.pumpAndSettle();
        expect(consent.value, expected);
        expect(find.byType(ConsentCard), findsNothing);
        expect(await store.read(), expected);
      });
    }
  });

  group('with the gate', () {
    testWidgets('nothing is sent while the card waits, a level opens past it, '
        'and Allow sends opened once and then the level', (tester) async {
      _size(tester, const Size(1280, 800));
      final client = _RecordingClient();
      var session = await _extensionSession(client);
      await tester.pumpWidget(await _list(session: session));
      await tester.pumpAndSettle();
      expect(find.byType(ConsentCard), findsOneWidget);

      // The card stands in front of nothing.
      await _openLevel(tester, en, 1);
      expect(find.byType(GameScreen), findsOneWidget);
      await _back(tester);
      expect(await _sent(tester, client), isEmpty);

      await tester.tap(find.bySemanticsLabel(en.consentAllow));
      await tester.pumpAndSettle();
      expect(await _sent(tester, client), ['opened']);

      await _openLevel(tester, en, 2);
      await _back(tester);
      expect(await _sent(tester, client), ['opened', 'level_started']);

      // The next launch: the answer is kept, so no card, and opened goes as
      // the game opens.
      client.sent.clear();
      session = await _extensionSession(client);
      expect(await _sent(tester, client), ['opened']);
      await tester.pumpWidget(await _list(session: session));
      await tester.pumpAndSettle();
      expect(find.byType(ConsentCard), findsNothing);
    });

    testWidgets('No thanks sends nothing, now or after a restart', (
      tester,
    ) async {
      _size(tester, const Size(1280, 800));
      final client = _RecordingClient();
      var session = await _extensionSession(client);
      await tester.pumpWidget(await _list(session: session));
      await tester.pumpAndSettle();

      await tester.tap(find.bySemanticsLabel(en.consentDecline));
      await tester.pumpAndSettle();
      await _openLevel(tester, en, 1);
      await _back(tester);
      expect(await _sent(tester, client), isEmpty);

      session = await _extensionSession(client);
      await tester.pumpWidget(await _list(session: session));
      await tester.pumpAndSettle();
      expect(find.byType(ConsentCard), findsNothing);
      await _openLevel(tester, en, 2);
      await _back(tester);
      expect(await _sent(tester, client), isEmpty);
    });

    testWidgets('the About row turns the counts on and off again', (
      tester,
    ) async {
      _size(tester, const Size(1280, 800));
      final client = _RecordingClient();
      final session = await _extensionSession(client);
      await tester.pumpWidget(await _list(session: session));
      await tester.pumpAndSettle();

      // Unanswered, from About: the row says Off, and pressing it is an Allow.
      await tester.tap(find.bySemanticsLabel(en.about));
      await tester.pumpAndSettle();
      await tester.tap(find.text(en.aboutCountsOff));
      await tester.pumpAndSettle();
      expect(session.consent!.value, ConsentChoice.allowed);
      expect(await _sent(tester, client), ['opened']);

      await tester.tap(find.text(en.aboutCountsOn));
      await tester.pumpAndSettle();
      expect(session.consent!.value, ConsentChoice.declined);
      expect(
        await ConsentStore(SharedPreferencesAsync()).read(),
        ConsentChoice.declined,
      );

      // Back on the list the question has been answered, and a level played
      // with the counts off sends nothing.
      await _back(tester);
      expect(find.byType(ConsentCard), findsNothing);
      await _openLevel(tester, en, 1);
      await _back(tester);
      expect(await _sent(tester, client), ['opened']);
    });
  });

  group('the About row', () {
    testWidgets('is a switch a screen reader can press, both ways', (
      tester,
    ) async {
      _size(tester, const Size(1280, 800));
      final consent = AnalyticsConsent(choice: ConsentChoice.declined);
      await tester.pumpWidget(_host(_about(consent)));
      await tester.pumpAndSettle();

      final off = find.bySemanticsLabel(
        '${en.aboutCountsOff}\n${en.aboutCountsOffDetail}',
      );
      expect(
        tester.getSemantics(off),
        isSemantics(
          hasToggledState: true,
          isToggled: false,
          isButton: false,
          hasTapAction: true,
        ),
      );
      // In the build that asks, the line under Privacy has moved into this
      // row, where it is true only while the counts are on.
      expect(find.text(en.aboutPrivacyCounts), findsNothing);
      // Pressing Off is an Allow, and a player may press it before reading the
      // card, so Off says what turning it on sends, not only that nothing
      // goes now.
      for (final fact in [
        'The game sends nothing.',
        'Turn this on to send',
        'anonymous counts',
        'help find unclear levels',
      ]) {
        expect(en.aboutCountsOffDetail, contains(fact));
      }

      tester.semantics.tap(
        find.semantics.byLabel(
          '${en.aboutCountsOff}\n${en.aboutCountsOffDetail}',
        ),
      );
      await tester.pumpAndSettle();
      expect(consent.value, ConsentChoice.allowed);
      final on = find.bySemanticsLabel(
        '${en.aboutCountsOn}\n${en.aboutPrivacyCounts}',
      );
      expect(
        tester.getSemantics(on),
        isSemantics(hasToggledState: true, isToggled: true, hasTapAction: true),
      );

      tester.semantics.tap(
        find.semantics.byLabel('${en.aboutCountsOn}\n${en.aboutPrivacyCounts}'),
      );
      await tester.pumpAndSettle();
      expect(consent.value, ConsentChoice.declined);
    });

    for (final browser in [false, true]) {
      testWidgets('is reached and pressed by keys alone'
          '${browser ? ', as a browser sends them' : ''}', (tester) async {
        _size(tester, const Size(1280, 800));
        final consent = AnalyticsConsent(choice: ConsentChoice.unasked);
        await tester.pumpWidget(_host(_about(consent), browser: browser));
        await tester.pumpAndSettle();

        final back = find.byIcon(Icons.arrow_back);
        final privacy = find.bySemanticsLabel(en.aboutPrivacy);
        final counts = find.bySemanticsLabel(RegExp('^${en.aboutCountsOff}'));
        final contact = find.bySemanticsLabel(
          RegExp('^${RegExp.escape(en.aboutContact)}\n'),
        );
        final licences = find.bySemanticsLabel(en.aboutLicences);
        for (final (index, expected) in [
          back,
          privacy,
          counts,
          contact,
          licences,
        ].indexed) {
          await _press(tester, LogicalKeyboardKey.tab);
          _expectFocusOn(tester, expected, reason: 'stop ${index + 1}');
          _expectOneRingOnFocus(tester);
        }

        await _press(tester, LogicalKeyboardKey.tab);
        await _press(tester, LogicalKeyboardKey.tab);
        await _press(tester, LogicalKeyboardKey.tab);
        _expectFocusOn(tester, counts);
        await _press(tester, LogicalKeyboardKey.enter);
        expect(consent.value, ConsentChoice.allowed);
        // The row is still where the keyboard is, and now says On.
        _expectFocusOn(
          tester,
          find.bySemanticsLabel(RegExp('^${en.aboutCountsOn}')),
        );
        _expectOneRingOnFocus(tester);
        await _press(tester, LogicalKeyboardKey.space);
        expect(consent.value, ConsentChoice.declined);
        _expectOneRingOnFocus(tester);
      });
    }
  });

  group('by keyboard', () {
    for (final (window, locale) in const [
      (Size(1280, 800), Locale('en')),
      (Size(390, 844), Locale('en')),
      (Size(1280, 800), Locale('ar')),
      (Size(1280, 800), Locale('ur')),
    ]) {
      final name =
          '${window.width.toInt()}x${window.height.toInt()} '
          '${locale.languageCode}';

      testWidgets('the card is Tab stops in reading order, $name', (
        tester,
      ) async {
        _size(tester, window);
        final text = lookupAppLocalizations(locale);
        final consent = AnalyticsConsent(choice: ConsentChoice.unasked);
        await tester.pumpWidget(
          await _list(consent: consent, open: _recordInto([]), locale: locale),
        );
        await tester.pumpAndSettle();

        final order = <Finder>[
          find.bySemanticsLabel(text.about),
          find.byIcon(Icons.language),
          find.bySemanticsLabel(text.aboutPrivacy),
          find.bySemanticsLabel(text.consentDecline),
          find.bySemanticsLabel(text.consentAllow),
          _card(text, 1),
          _card(text, 2),
        ];
        for (final (index, expected) in order.indexed) {
          await _press(tester, LogicalKeyboardKey.tab);
          _expectFocusOn(tester, expected, reason: 'stop ${index + 1}');
          _expectOneRingOnFocus(tester);
        }
      });

      testWidgets('Allow from the keyboard hands it on to the first level, '
          '$name', (tester) async {
        _size(tester, window);
        final text = lookupAppLocalizations(locale);
        final consent = AnalyticsConsent(choice: ConsentChoice.unasked);
        await tester.pumpWidget(
          await _list(consent: consent, open: _recordInto([]), locale: locale),
        );
        await tester.pumpAndSettle();

        await _tabTo(tester, find.bySemanticsLabel(text.consentAllow));
        await _press(tester, LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(consent.value, ConsentChoice.allowed);
        expect(find.byType(ConsentCard), findsNothing);
        _expectFocusOn(tester, _card(text, 1));
        _expectOneRingOnFocus(tester);
      });
    }

    for (final browser in [false, true]) {
      testWidgets('No thanks from the keyboard hands it on to the first level'
          '${browser ? ', as a browser sends it' : ''}', (tester) async {
        _size(tester, const Size(1280, 800));
        final consent = AnalyticsConsent(choice: ConsentChoice.unasked);
        await tester.pumpWidget(
          await _list(
            consent: consent,
            open: _recordInto([]),
            browser: browser,
          ),
        );
        await tester.pumpAndSettle();

        await _tabTo(tester, find.bySemanticsLabel(en.consentDecline));
        await _press(tester, LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(consent.value, ConsentChoice.declined);
        _expectFocusOn(tester, _card(en, 1));
        _expectOneRingOnFocus(tester);

        // And Tab carries on from there, not from the top of the list.
        await _press(tester, LogicalKeyboardKey.tab);
        _expectFocusOn(tester, _card(en, 2));
      });
    }
  });

  group('right to left', () {
    for (final code in ['ar', 'ur']) {
      testWidgets('in $code the card is the mirror image', (tester) async {
        _size(tester, const Size(1280, 800));
        final locale = Locale(code);
        final text = lookupAppLocalizations(locale);
        await tester.pumpWidget(
          await _list(
            consent: AnalyticsConsent(choice: ConsentChoice.unasked),
            open: _recordInto([]),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          Directionality.of(tester.element(find.byType(ConsentCard))),
          TextDirection.rtl,
        );

        final card = tester.getRect(find.byType(ConsentCard));
        final icon = tester.getRect(find.byIcon(Icons.insights_outlined));
        final title = tester.getRect(find.text(text.consentTitle));
        final link = tester.getRect(find.bySemanticsLabel(text.aboutPrivacy));
        final decline = tester.getRect(
          find.bySemanticsLabel(text.consentDecline),
        );
        final allow = tester.getRect(find.bySemanticsLabel(text.consentAllow));

        // The icon at the start, which is the right; the title after it.
        expect(icon.right, closeTo(card.right - 16, 2));
        expect(title.right, lessThanOrEqualTo(icon.left));
        // The link on the start side, the answers on the end side, and No
        // thanks read first.
        expect(link.right, closeTo(card.right - 16, 2));
        expect(allow.left, closeTo(card.left + 16, 2));
        expect(decline.left, greaterThan(allow.right));
        expect(link.left, greaterThan(decline.right));
      });
    }

    testWidgets('in English the same card reads left to right', (tester) async {
      _size(tester, const Size(1280, 800));
      await tester.pumpWidget(
        await _list(
          consent: AnalyticsConsent(choice: ConsentChoice.unasked),
          open: _recordInto([]),
        ),
      );
      await tester.pumpAndSettle();
      final card = tester.getRect(find.byType(ConsentCard));
      final link = tester.getRect(find.bySemanticsLabel(en.aboutPrivacy));
      final decline = tester.getRect(find.bySemanticsLabel(en.consentDecline));
      final allow = tester.getRect(find.bySemanticsLabel(en.consentAllow));
      expect(link.left, closeTo(card.left + 16, 2));
      expect(allow.right, closeTo(card.right - 16, 2));
      expect(decline.right, lessThan(allow.left));
    });

    // The toggle glyphs are drawn for left to right. A Switch puts its knob at
    // the end of the track when on, which is the left in Arabic and Urdu, so
    // an unturned glyph would show an Urdu On as the English Off.
    for (final code in ['ar', 'ur', 'en']) {
      final rtl = code != 'en';
      testWidgets('in $code the About switch has its knob at the '
          '${rtl ? 'left' : 'right'} when on, both ways', (tester) async {
        _size(tester, const Size(1280, 800));
        final consent = AnalyticsConsent(choice: ConsentChoice.declined);
        await tester.pumpWidget(_host(_about(consent), locale: Locale(code)));
        await tester.pumpAndSettle();
        expect(
          Directionality.of(tester.element(find.byIcon(Icons.toggle_off))),
          rtl ? TextDirection.rtl : TextDirection.ltr,
        );

        expect(
          _knobSide(tester, Icons.toggle_off),
          rtl ? 1 : -1,
          reason: 'Off',
        );

        await tester.tap(find.byIcon(Icons.toggle_off));
        await tester.pumpAndSettle();
        expect(consent.value, ConsentChoice.allowed);
        expect(_knobSide(tester, Icons.toggle_on), rtl ? -1 : 1, reason: 'On');

        await tester.tap(find.byIcon(Icons.toggle_on));
        await tester.pumpAndSettle();
        expect(consent.value, ConsentChoice.declined);
        expect(
          _knobSide(tester, Icons.toggle_off),
          rtl ? 1 : -1,
          reason: 'Off again',
        );
      });
    }
  });

  // The card is what the player agrees to, so it has to be there, in their
  // language, and fit, in every language the game speaks -- on a phone and in
  // the extension's desktop tab.
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('in ${locale.languageCode} the card and the row are translated '
        'and fit', (tester) async {
      final text = lookupAppLocalizations(locale);
      if (locale.languageCode != 'en') {
        for (final (key, value, english) in [
          ('consentTitle', text.consentTitle, en.consentTitle),
          ('consentBody', text.consentBody, en.consentBody),
          ('consentAllow', text.consentAllow, en.consentAllow),
          ('consentDecline', text.consentDecline, en.consentDecline),
          ('aboutCountsOn', text.aboutCountsOn, en.aboutCountsOn),
          ('aboutCountsOff', text.aboutCountsOff, en.aboutCountsOff),
          (
            'aboutCountsOffDetail',
            text.aboutCountsOffDetail,
            en.aboutCountsOffDetail,
          ),
        ]) {
          expect(value.trim(), isNotEmpty, reason: key);
          expect(value, isNot(english), reason: key);
        }
      }

      // The card on its own, at the width the level list gives it on a
      // phone and in the column of a desktop tab: 390 less the cards' 16 and
      // 26, and 640 less 16 either side. On its own because the level cards
      // under it are not what this checks, and the test font, whose every
      // glyph is a square, is wider than any real face -- which is also what
      // makes a fit here a safe one.
      for (final (window, width) in const [
        (Size(390, 844), 348.0),
        (Size(1280, 800), 608.0),
      ]) {
        _size(tester, window);
        await tester.pumpWidget(
          _host(
            Scaffold(
              body: SingleChildScrollView(
                child: Center(
                  child: SizedBox(
                    width: width,
                    child: ConsentCard(
                      consent: AnalyticsConsent(choice: ConsentChoice.unasked),
                      open: _recordInto([]),
                    ),
                  ),
                ),
              ),
            ),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(text.consentTitle), findsOneWidget);
        expect(find.text(text.consentBody), findsOneWidget);
        final card = tester.getRect(find.byType(ConsentCard));
        for (final part in [
          find.bySemanticsLabel(text.aboutPrivacy),
          find.bySemanticsLabel(text.consentDecline),
          find.bySemanticsLabel(text.consentAllow),
        ]) {
          expect(card.contains(tester.getRect(part).center), isTrue);
        }

        await tester.pumpWidget(
          _host(
            _about(AnalyticsConsent(choice: ConsentChoice.allowed)),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(text.aboutCountsOn), findsOneWidget);
      }
    });
  }
}

class _RecordingClient implements Client {
  final sent = <String>[];

  @override
  Future<void> post(String url, String body) async {
    sent.add(body);
  }

  List<Object?> get events => [
    for (final body in sent)
      (jsonDecode(body) as Map<String, Object?>)['event'],
  ];
}

/// The events posted so far. A send posts on a zero-length timer, which a
/// widget test's clock runs only when it is pumped.
Future<List<Object?>> _sent(
  WidgetTester tester,
  _RecordingClient client,
) async {
  // With a duration: a pump without one runs no timer at all.
  await tester.pump(Duration.zero);
  return client.events;
}

/// A launch of the Chrome extension, as `main` opens it, with an endpoint.
Future<ReportingSession> _extensionSession(_RecordingClient client) =>
    Reporting.openSession(
      access: const Access(unlocked: 3, calendarSkipped: false),
      consent: ConsentStore(SharedPreferencesAsync()),
      edition: 'full',
      version: '0.1.0',
      endpoint: 'https://example.invalid/e',
      surface: 'extension',
      client: client,
    );

Future<bool> Function(Uri) _recordInto(List<Uri> opened) => (uri) async {
  opened.add(uri);
  return true;
};

void _size(WidgetTester tester, Size window) {
  tester.view.physicalSize = window;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget _host(Widget home, {Locale? locale, bool browser = false}) =>
    MaterialApp(
      shortcuts: browser ? _browserShortcuts() : null,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      theme: CourierTheme.build(),
      builder: CourierTheme.surface(),
      home: home,
    );

AboutScreen _about(AnalyticsConsent consent) => AboutScreen(
  open: _recordInto([]),
  consent: consent,
  contactUrl: 'https://github.com/example/courier-bot/issues',
);

Future<Widget> _list({
  AnalyticsConsent? consent,
  ReportingSession? session,
  Future<bool> Function(Uri)? open,
  Locale locale = const Locale('en'),
  bool browser = false,
}) async => _host(
  LevelSelectScreen(
    progression: await ProgressionController.create(
      catalog: LevelCatalog([for (var i = 1; i <= 3; i++) _level(i)]),
      repository: _NoProgress(),
      unlockedCount: 3,
    ),
    language: LocaleController(SharedPreferencesAsync(), initial: locale),
    analytics: session?.analytics ?? const NoAnalytics(),
    consent: session?.consent ?? consent,
    open: open,
  ),
  locale: locale,
  browser: browser,
);

/// Which side of its mark a toggle's knob is drawn on screen: -1 the left, 1
/// the right.
///
/// The Material glyphs draw the knob 7/24 of the way across for Off and 17/24
/// for On, left to right. Where that point lands, through every transform
/// between the glyph and the screen, is where the player sees it.
int _knobSide(WidgetTester tester, IconData icon) {
  final glyph = tester.renderObject<RenderBox>(
    find.descendant(of: find.byIcon(icon), matching: find.byType(RichText)),
  );
  final across = icon == Icons.toggle_on ? 17 / 24 : 7 / 24;
  final knob = glyph.localToGlobal(
    Offset(glyph.size.width * across, glyph.size.height / 2),
  );
  final centre = glyph.localToGlobal(glyph.size.center(Offset.zero));
  return (knob.dx - centre.dx).sign.toInt();
}

Finder _card(AppLocalizations text, int number) =>
    find.bySemanticsLabel(text.levelCardNotSolved(number, 'Level $number'));

Future<void> _openLevel(
  WidgetTester tester,
  AppLocalizations text,
  int number,
) async {
  await tester.tap(_card(text, number));
  await tester.pumpAndSettle();
  expect(
    tester.widget<GameScreen>(find.byType(GameScreen)).levelNumber,
    number,
  );
}

Future<void> _back(WidgetTester tester) async {
  await tester.state<NavigatorState>(find.byType(Navigator).first).maybePop();
  await tester.pumpAndSettle();
}

LevelDefinition _level(int number) => LevelDefinition(
  schemaVersion: 2,
  id: 'consent-${'$number'.padLeft(3, '0')}',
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
);

class _NoProgress implements ProgressRepository {
  @override
  Future<ProgressState> load() async => ProgressState.empty();

  @override
  Future<void> save(ProgressState progress) async {}
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
  await tester.pump();
}

Future<void> _tabTo(WidgetTester tester, Finder control) async {
  for (var i = 0; i < 12 && !_focusIsOn(tester, control); i++) {
    await _press(tester, LogicalKeyboardKey.tab);
  }
  _expectFocusOn(tester, control);
}

bool _focusIsOn(WidgetTester tester, Finder control) {
  final focus = FocusManager.instance.primaryFocus;
  if (focus == null || focus.context == null) {
    return false;
  }
  final centre = focus.rect.center;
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

/// One ring painted, and round the focused control (D-069).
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

/// Flutter's keys in a browser, which is where the Chrome extension runs:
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
