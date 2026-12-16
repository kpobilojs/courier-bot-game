import 'package:courier_bot/theme/tactile_press.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier_bot/l10n/app_localizations.dart';

void main() {
  Future<void> pumpPress(
    WidgetTester tester, {
    bool enabled = true,
    bool reduceMotion = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: const MediaQueryData().copyWith(
            disableAnimations: reduceMotion,
          ),
          child: Center(
            child: TactilePress(
              enabled: enabled,
              child: const SizedBox(
                key: ValueKey('surface'),
                width: 120,
                height: 48,
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('moves and compresses an enabled surface while pressed', (
    tester,
  ) async {
    await pumpPress(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('surface'))),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      0.975,
    );
    expect(
      tester.widget<AnimatedSlide>(find.byType(AnimatedSlide)).offset.dy,
      greaterThan(0),
    );

    await gesture.up();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    expect(
      tester.widget<AnimatedSlide>(find.byType(AnimatedSlide)).offset,
      Offset.zero,
    );
  });

  testWidgets('disabled surfaces do not move', (tester) async {
    await pumpPress(tester, enabled: false);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('surface'))),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    expect(
      tester.widget<AnimatedSlide>(find.byType(AnimatedSlide)).offset,
      Offset.zero,
    );
    await gesture.up();
  });

  testWidgets('remove-animations makes the press transition instantaneous', (
    tester,
  ) async {
    await pumpPress(tester, reduceMotion: true);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('surface'))),
    );
    await tester.pump();

    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).duration,
      Duration.zero,
    );
    expect(
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
      0.975,
    );
    await gesture.up();
  });

  testWidgets('builder receives press state and contact shadow stays fixed', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Center(
          child: TactilePress(
            shadowColor: Colors.black38,
            builder: (context, pressed) => SizedBox(
              key: const ValueKey('built-surface'),
              width: 120,
              height: 48,
              child: Text(pressed ? 'pressed' : 'idle'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('idle'), findsOneWidget);
    expect(find.byType(Stack), findsOneWidget);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('built-surface'))),
    );
    await tester.pump();

    expect(find.text('pressed'), findsOneWidget);
    expect(find.byType(Transform), findsWidgets);

    await gesture.up();
    await tester.pump();
    expect(find.text('idle'), findsOneWidget);
  });
}
