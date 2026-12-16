import 'dart:io';

import 'package:courier_bot/game/domain/level_definition.dart';
import 'package:courier_bot/game/presentation/coach_arrow.dart';
import 'package:courier_bot/game/presentation/game_screen.dart';
import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:courier_bot/levels/level_catalog.dart';
import 'package:courier_bot/levels/level_loader.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The coach arrow and the platform's "remove animations" setting (D-069).
///
/// `docs/UI_MATERIAL_SYSTEM.md` has no idle animations, and removes motion
/// when the platform asks. The arrow bounced for as long as it pointed, which
/// was both; with motion off it now stands still over the key it points at.
void main() {
  Finder arrow() => find.byWidgetPredicate(
    (widget) =>
        widget is CustomPaint &&
        widget.painter.runtimeType.toString() == '_ArrowPainter',
  );

  // One theme for every pump. A theme built afresh compares unequal, and the
  // app then animates from one to the other, which is a running animation
  // that has nothing to do with the arrow.
  final theme = CourierTheme.build();

  Widget host({required bool still, required bool pointing}) => MaterialApp(
    theme: theme,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: still),
      child: child!,
    ),
    home: Scaffold(
      body: Center(
        child: CoachArrow(
          pointing: pointing,
          child: const SizedBox(key: Key('key'), width: 96, height: 48),
        ),
      ),
    ),
  );

  testWidgets('with motion off the arrow stands still over its key', (
    tester,
  ) async {
    await tester.pumpWidget(host(still: true, pointing: true));

    expect(arrow(), findsOneWidget, reason: 'still visible');
    final key = tester.getRect(find.byKey(const Key('key')));
    final at = tester.getRect(arrow());
    // Still pointing: centred over the key, at the rest position 6 dp above.
    expect(at.center.dx, closeTo(key.center.dx, 0.5));
    expect(at.bottom, closeTo(key.top - 6, 0.5));

    expect(tester.hasRunningAnimations, isFalse);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 115));
      expect(tester.getRect(arrow()), at, reason: 'moved after ${i + 1} beats');
    }
    // A bounce repeats forever, so this would time out if one were running.
    await tester.pumpAndSettle();
  });

  testWidgets('with motion on it bounces, so the test above means something', (
    tester,
  ) async {
    await tester.pumpWidget(host(still: false, pointing: true));
    final at = tester.getRect(arrow());

    await tester.pump(const Duration(milliseconds: 345));
    expect(tester.hasRunningAnimations, isTrue);
    expect(tester.getRect(arrow()).top, greaterThan(at.top + 2));
  });

  testWidgets('switching motion off mid-bounce puts the arrow at rest', (
    tester,
  ) async {
    await tester.pumpWidget(host(still: false, pointing: true));
    final rest = tester.getRect(arrow());
    await tester.pump(const Duration(milliseconds: 345));
    expect(tester.getRect(arrow()), isNot(rest));

    await tester.pumpWidget(host(still: true, pointing: true));
    await tester.pump();
    expect(tester.getRect(arrow()), rest);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('the guided first level settles with motion off', (tester) async {
    // The whole screen, not just the arrow: with the setting on nothing on the
    // lesson's first frame may keep a ticker going.
    final level = const LevelLoader().decode(
      File(
        LevelCatalog.allPaths.firstWhere(
          (path) => path.endsWith('/starter-001.json'),
        ),
      ).readAsStringSync(),
    );
    expect(level.demo, isNotEmpty);
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_game(level, still: true));
    await tester.pumpAndSettle();

    expect(
      find.byWidgetPredicate((w) => w is CoachArrow && w.pointing),
      findsOneWidget,
    );
    expect(arrow(), findsOneWidget);
  });
}

Widget _game(LevelDefinition level, {required bool still}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  theme: CourierTheme.build(),
  builder: CourierTheme.surface(
    (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: still),
      child: child!,
    ),
  ),
  home: GameScreen(
    level: level,
    levelNumber: 1,
    levelCount: 1,
    showDemo: true,
    onCompleted: (_) async {},
  ),
);
