import 'dart:io';
import 'dart:ui' show BoxHeightStyle;

import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/direction.dart';
import 'package:courier_bot/game/domain/grid_position.dart';
import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/domain/solver.dart';
import 'package:courier_bot/game/presentation/board_view.dart';
import 'package:courier_bot/game/presentation/game_arrangement.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/game/presentation/screen_layout.dart';
import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:courier_bot/l10n/languages.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:courier_bot/levels/level_select_screen.dart';
import 'package:courier_bot/persistence/progress_repository.dart';
import 'package:courier_bot/persistence/progress_state.dart';
import 'package:courier_bot/progression/progression_controller.dart';
import 'package:courier_bot/review/review_invitation.dart';
import 'package:courier_bot/review/review_invitation_prompt.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:courier_bot/theme/material_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _listing = 'https://chromewebstore.google.com/detail/courier-bot/abc';
const _ask = 'Enjoying Courier Bot? A rating helps other players find it.';

/// The invitation as a player meets it: after a delivery, in the console
/// under the line that says so, and out of the way of everything else
/// (D-052).
void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  final opened = <Uri>[];
  setUp(opened.clear);

  Future<ReviewInvitation> invitation() async {
    return (await ReviewInvitation.load(
      SharedPreferencesAsync(),
      url: _listing,
      open: (uri) async {
        opened.add(uri);
        return true;
      },
    ))!;
  }

  /// Pumps one level as the catalogue's [number]th, the way the level list
  /// would.
  Future<void> pumpLevel(
    WidgetTester tester, {
    required ReviewInvitation? invitation,
    required int number,
    LevelDefinition? level,
    VoidCallback? onNext,
    Size size = const Size(1080, 2400),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(
          (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: textScale,
            maxScaleFactor: textScale,
            child: child!,
          ),
        ),
        home: GameScreen(
          level: level ?? _level('screen-test'),
          levelNumber: number,
          levelCount: 50,
          onCompleted: (_) async {},
          onNext: onNext,
          reviewInvitation: invitation,
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tapCommand(WidgetTester tester, String label) async {
    final button = find.text(label).last;
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
  }

  /// Delivers the parcel on the small level by stepping through it.
  Future<void> deliver(WidgetTester tester) async {
    for (final label in ['Pick / Drop', 'Forward', 'Forward', 'Pick / Drop']) {
      await tapCommand(tester, label);
    }
    await stepToTheEnd(tester, 4);
  }

  testWidgets('finishing level 29 invites, and play carries on around it', (
    tester,
  ) async {
    final level = _bundled('starter-014');
    var next = 0;
    await pumpLevel(
      tester,
      invitation: await invitation(),
      number: 29,
      level: level,
      onNext: () => next += 1,
    );
    await enterAndRun(tester, level);

    expect(find.text('Delivery complete'), findsOneWidget);
    expect(find.text(_ask), findsOneWidget);
    expect(find.text('Rate it'), findsOneWidget);
    expect(find.text('No thanks'), findsOneWidget);

    // Nothing to answer before moving on: Next works with it showing.
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(next, 1);
  });

  testWidgets('finishing level 50 invites too', (tester) async {
    await pumpLevel(tester, invitation: await invitation(), number: 50);
    await deliver(tester);

    expect(find.text(_ask), findsOneWidget);
  });

  testWidgets('Rate it opens the listing and puts the invitation away', (
    tester,
  ) async {
    await pumpLevel(tester, invitation: await invitation(), number: 29);
    await deliver(tester);

    await tester.tap(find.text('Rate it'));
    await tester.pumpAndSettle();

    expect(opened, [Uri.parse(_listing)]);
    expect(find.byType(ReviewInvitationPrompt), findsNothing);
    expect(
      find.text('Delivery complete'),
      findsOneWidget,
      reason: 'The solved level stays solved; only the invitation goes.',
    );
  });

  testWidgets('No thanks puts it away, and a restart does not bring it back', (
    tester,
  ) async {
    await pumpLevel(tester, invitation: await invitation(), number: 29);
    await deliver(tester);

    await tester.tap(find.text('No thanks'));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewInvitationPrompt), findsNothing);
    expect(opened, isEmpty);

    // A restart: the tree is thrown away and the invitation read back from
    // storage, as a new page load would.
    await tester.pumpWidget(const SizedBox());
    await pumpLevel(tester, invitation: await invitation(), number: 29);
    await deliver(tester);

    expect(find.text('Delivery complete'), findsOneWidget);
    expect(find.byType(ReviewInvitationPrompt), findsNothing);
  });

  testWidgets('delivering the same level again does not invite again', (
    tester,
  ) async {
    await pumpLevel(tester, invitation: await invitation(), number: 29);
    await deliver(tester);
    expect(find.text(_ask), findsOneWidget);

    // Editing is going back to play: the invitation goes with the delivery.
    await tester.tap(find.byTooltip('Clear Main'));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewInvitationPrompt), findsNothing);

    await deliver(tester);

    expect(find.text('Delivery complete'), findsOneWidget);
    expect(find.byType(ReviewInvitationPrompt), findsNothing);
  });

  testWidgets('a build without a listing never invites', (tester) async {
    final none = await ReviewInvitation.load(
      SharedPreferencesAsync(),
      url: '',
      open: (_) async => true,
    );
    expect(none, isNull);

    await pumpLevel(tester, invitation: none, number: 29);
    await deliver(tester);

    expect(find.text('Delivery complete'), findsOneWidget);
    expect(find.byType(ReviewInvitationPrompt), findsNothing);
  });

  testWidgets('the catalogue position decides, not the level id', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    // Built the way the real catalogue is: the level called `starter-014` sits
    // at position 29, and something else sits at 14 (D-055).
    final levels = [
      for (var position = 1; position <= 30; position++)
        _level(
          position == 29
              ? 'starter-014'
              : position == 14
              ? 'starter-029'
              : 'position-$position',
        ),
    ];
    final progression = await ProgressionController.create(
      catalog: LevelCatalog(levels),
      repository: _MemoryProgressRepository(),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: LevelSelectScreen(
          progression: progression,
          language: LocaleController(SharedPreferencesAsync()),
          reviewInvitation: await invitation(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // By the number on the card: a card named for a real level id shows that
    // level's translated title, not the one given here.
    Future<void> play(int position) async {
      final card = find.text('$position');
      await tester.scrollUntilVisible(
        card,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(card);
      await tester.pumpAndSettle();
      await deliver(tester);
    }

    await play(14);
    expect(find.text('Delivery complete'), findsOneWidget);
    expect(
      find.byType(ReviewInvitationPrompt),
      findsNothing,
      reason: 'starter-029 is at position 14, which is not an anchor.',
    );

    Navigator.of(tester.element(find.byType(GameScreen))).pop();
    await tester.pumpAndSettle();
    await play(29);
    expect(find.byType(ReviewInvitationPrompt), findsOneWidget);
  });

  testWidgets('the board keeps its size when the invitation arrives', (
    tester,
  ) async {
    // The console takes the least it needs and the board the rest, so an
    // invitation that grew the console would shrink the plate at the moment
    // it was solved. Measured against the same delivery with no invitation.
    for (final size in [const Size(1080, 2400), const Size(1920, 2880)]) {
      final boards = <Size>[];
      for (final invite in [false, true]) {
        await tester.pumpWidget(const SizedBox());
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        await pumpLevel(
          tester,
          invitation: invite ? await invitation() : null,
          number: 50,
          size: size,
        );
        await deliver(tester);
        expect(
          find.byType(ReviewInvitationPrompt),
          invite ? findsOneWidget : findsNothing,
        );
        boards.add(tester.getSize(find.byType(BoardView)));
      }
      expect(boards.last, boards.first, reason: 'At ${size / 3} dp.');
    }
  });

  testWidgets('beside the board, on a desktop, it shows whole and moves no '
      'key', (tester) async {
    // A 1280x800 tab stands the board beside the column (D-070). The board
    // takes nothing from the console there, so the console is not held: it
    // grows up from the foot to show the whole invitation, and the keys under
    // it stay where the player left them. Measured against the same delivery
    // with no invitation.
    const desktop = Size(3840, 2400);
    Rect rectOf(Finder finder) => tester.getRect(finder);
    final shell = find.byWidgetPredicate(
      (widget) =>
          widget is CourierMaterialSurface &&
          widget.tone == CourierSurfaceTone.shell,
    );
    Rect keyOf(String label) => rectOf(
      find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first,
    );

    final seen = <bool, Map<String, Rect>>{};
    for (final invite in [false, true]) {
      await tester.pumpWidget(const SizedBox());
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await pumpLevel(
        tester,
        invitation: invite ? await invitation() : null,
        number: 29,
        size: desktop,
        onNext: () {},
      );
      await deliver(tester);
      expect(
        tester
            .renderObject<RenderGameArrangement>(find.byType(GameArrangement))
            .arrangement,
        BoardArrangement.horizontal,
      );
      expect(
        find.byType(ReviewInvitationPrompt),
        invite ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
      seen[invite] = {
        'board': rectOf(find.byType(BoardView)),
        'console': rectOf(shell),
        'panel': rectOf(find.text('Delivery complete')),
        for (final label in ['Forward', 'Pick / Drop', 'Next'])
          label: keyOf(label),
      };
    }

    final (without, withIt) = (seen[false]!, seen[true]!);
    expect(withIt['board'], without['board'], reason: 'the board moved');
    for (final label in ['Forward', 'Pick / Drop', 'Next']) {
      expect(withIt[label], without[label], reason: '$label moved');
    }
    // Still at the foot, and taller by the invitation.
    expect(withIt['console']!.bottom, 800);
    expect(withIt['console']!.top, lessThan(without['console']!.top));
    expect(
      withIt['console']!.top,
      greaterThanOrEqualTo(withIt['panel']!.bottom),
      reason: 'The console grew up over the solved-level panel.',
    );

    // The whole of it in view, inside the console, with nothing to scroll.
    final prompt = rectOf(find.byType(ReviewInvitationPrompt));
    final viewport = rectOf(
      find.descendant(of: shell, matching: find.byType(Scrollable)).first,
    );
    expect(viewport.contains(prompt.topLeft), isTrue);
    expect(viewport.contains(prompt.bottomRight - const Offset(1, 1)), isTrue);
    expect(
      tester
          .state<ScrollableState>(
            find.descendant(of: shell, matching: find.byType(Scrollable)).first,
          )
          .position
          .maxScrollExtent,
      0,
    );
    expect(prompt.right, lessThanOrEqualTo(withIt['board']!.left));
    for (final label in ['Rate it', 'No thanks']) {
      expect(viewport.contains(rectOf(find.text(label)).center), isTrue);
    }

    // And it answers there: No thanks puts it away and the console goes back.
    await tester.tap(find.text('No thanks'));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewInvitationPrompt), findsNothing);
    expect(rectOf(shell), without['console']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('on a 360x640 phone at 1.3x text it is in view and in bounds', (
    tester,
  ) async {
    await pumpLevel(
      tester,
      invitation: await invitation(),
      number: 29,
      size: const Size(1080, 1920),
      textScale: 1.3,
      onNext: () {},
    );
    await deliver(tester);

    expect(tester.takeException(), isNull);
    final rate = tester.getRect(find.text('Rate it'));
    final next = tester.getRect(find.text('Next'));
    expect(
      rate.bottom,
      lessThan(next.top),
      reason:
          'Brought into view above the run bar, not left below the fold of '
          'the console it scrolls in.',
    );
  });

  testWidgets('a line of Urdu gets the height nastaliq needs', (tester) async {
    // The real face, because the test font has no metrics worth measuring:
    // what went wrong was nastaliq, which needs about 2.5 em a line, being
    // held to 1.35. On a phone the second line's ascenders then ran up
    // through the first.
    await tester.runAsync(() async {
      final face = File('assets/fonts/NotoNastaliqUrdu-400.ttf');
      final loader = FontLoader('Noto Nastaliq Urdu')
        ..addFont(Future.value(ByteData.sublistView(face.readAsBytesSync())));
      await loader.load();
    });
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    const urdu = Locale('ur');
    await tester.pumpWidget(
      MaterialApp(
        locale: urdu,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        // As the app does it: the reader's face at the front of the fallback
        // list, which is what puts the Urdu in nastaliq at all.
        builder: CourierTheme.surface(
          (context, child) => Theme(
            data: CourierTheme.forLocale(Theme.of(context), urdu),
            child: child!,
          ),
        ),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: ReviewInvitationPrompt(onRate: () {}, onDismiss: () {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final ask = lookupAppLocalizations(urdu).reviewInvite;
    final sentence = find.text(ask);
    final paragraph = tester.renderObject<RenderParagraph>(sentence);
    final lines = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: ask.length),
      boxHeightStyle: BoxHeightStyle.max,
    );
    expect(
      {for (final line in lines) line.top.round()}.length,
      greaterThan(1),
      reason: 'It takes a second line to run into the first.',
    );
    final size = Theme.of(
      tester.element(sentence),
    ).textTheme.bodyMedium!.fontSize!;
    for (final line in lines) {
      expect(
        line.bottom - line.top,
        greaterThanOrEqualTo(2 * size),
        reason: 'A line of nastaliq held to less than 2 em overlaps the next.',
      );
    }
  });

  testWidgets('its words and keys fit the console in every language at 1.3x', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    for (final locale in AppLocalizations.supportedLocales) {
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: CourierTheme.build(),
          builder: CourierTheme.surface(
            (context, child) => MediaQuery.withClampedTextScaling(
              minScaleFactor: 1.3,
              maxScaleFactor: 1.3,
              child: child!,
            ),
          ),
          home: Scaffold(
            body: Center(
              // The console's scrolling column on a 360 dp phone, less its
              // rim and padding, with a little to spare.
              child: SizedBox(
                width: 320,
                child: SingleChildScrollView(
                  child: ReviewInvitationPrompt(
                    // Fresh render objects per language: an overflow is
                    // reported once per object, so a reused one would hide
                    // every language after the first.
                    key: ValueKey(locale),
                    onRate: () {},
                    onDismiss: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.takeException(),
        isNull,
        reason: 'The invitation overflows in ${locale.languageCode}.',
      );
    }
  });
}

/// Steps through [steps] instructions and lets the last one land.
Future<void> stepToTheEnd(WidgetTester tester, int steps) async {
  for (var i = 0; i < steps; i++) {
    await tester.tap(find.byTooltip('Step forward one instruction'));
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.pumpAndSettle();
}

/// Types the solver's shortest program for [level] into the console and runs
/// it, so a real bundled level can be finished without a hand-kept solution.
Future<void> enterAndRun(WidgetTester tester, LevelDefinition level) async {
  final program = const LevelSolver().solve(level).program!;
  const labels = {
    RobotCommand.forward: 'Forward',
    RobotCommand.left: 'Left',
    RobotCommand.right: 'Right',
    RobotCommand.action: 'Pick / Drop',
    RobotCommand.procedure1: 'Call P1',
  };

  Future<void> type(List<RobotCommand> commands) async {
    for (final command in commands) {
      final key = find.text(labels[command]!).last;
      await tester.ensureVisible(key);
      await tester.pump();
      await tester.tap(key);
      await tester.pump();
    }
  }

  await type(program.main);
  if (program.procedure1.isNotEmpty) {
    final p1 = find.text('P1').first;
    await tester.ensureVisible(p1);
    await tester.tap(p1);
    await tester.pump();
    await type(program.procedure1);
  }

  final run = find.text('Run');
  await tester.ensureVisible(run);
  await tester.tap(run);
  for (var i = 0; i < 200; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (find.text('Delivery complete').evaluate().isNotEmpty) {
      break;
    }
  }
  await tester.pumpAndSettle();
  expect(find.text('Delivery complete'), findsOneWidget);
}

/// Read synchronously: real I/O never completes inside testWidgets' fake
/// async.
LevelDefinition _bundled(String id) {
  final path = LevelCatalog.allPaths.firstWhere(
    (path) => path.endsWith('$id.json'),
  );
  return const LevelLoader().decode(
    File(path).readAsStringSync(),
    sourceName: id,
  );
}

LevelDefinition _level(String id) {
  return LevelDefinition(
    schemaVersion: 2,
    id: id,
    packId: 'test',
    title: 'Screen test',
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

class _MemoryProgressRepository implements ProgressRepository {
  ProgressState saved = ProgressState.empty();

  @override
  Future<ProgressState> load() async => saved;

  @override
  Future<void> save(ProgressState progress) async {
    saved = progress;
  }
}
