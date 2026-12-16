import 'package:courier_bot/game/domain/command.dart';
import 'package:courier_bot/game/domain/program.dart';
import 'package:courier_bot/game/presentation/program_strip.dart';
import 'package:courier_bot/theme/courier_theme.dart';
import 'package:courier_bot/theme/material_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:courier_bot/l10n/app_localizations.dart';

/// A filled slot and an empty one must be the same size.
///
/// They were not. An empty slot was a 44 dp box; a filled one was a material
/// surface whose rim is laid out *around* its content, so it came out 50 and
/// the row grew as the player filled it -- on a full MAIN the last slot was
/// pushed off the end of the strip. Nothing caught it, because nothing said
/// the two had to agree.
void main() {
  Future<List<Size>> slotSizes(
    WidgetTester tester,
    List<RobotCommand> commands,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: CourierTheme.build(),
        builder: CourierTheme.surface(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: ProgramStrip(
                section: ProgramSection.main,
                title: 'MAIN',
                commands: commands,
                limit: 6,
                activeInstruction: null,
                failedInstruction: null,
                selected: true,
                canEdit: true,
                onSelect: () {},
                onEditSlot: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final slots = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          (widget.properties.label ?? '').startsWith('Slot '),
    );
    return [
      for (var i = 0; i < tester.widgetList(slots).length; i++)
        tester.getSize(slots.at(i)),
    ];
  }

  testWidgets('a slot is one size whether or not it holds a command', (
    tester,
  ) async {
    final empty = await slotSizes(tester, const []);
    expect(empty, isNotEmpty);
    expect(
      empty.toSet(),
      hasLength(1),
      reason: 'empty slots disagree with each other: $empty',
    );

    final mixed = await slotSizes(tester, const [
      RobotCommand.forward,
      RobotCommand.left,
      RobotCommand.action,
    ]);
    expect(
      mixed.toSet(),
      hasLength(1),
      reason: 'a filled slot is not an empty slot\'s size: $mixed',
    );
    expect(mixed.first, empty.first);
    expect(mixed.first.width, _Slot.extent);
  });

  testWidgets('a filled slot fills the box it is given', (tester) async {
    // The outer box being right is not enough. The material inside it collapsed
    // to the size of its glyph and sat in the top-left corner of its own
    // contact shadow, which is drawn at the box's full size -- so the shadow
    // was not under the slot, it was beside it. The size test above passed
    // throughout, because it measured the box.
    await slotSizes(tester, const [RobotCommand.forward]);
    final faces = find.byType(CourierMaterialSurface);
    expect(faces, findsWidgets);
    for (var i = 0; i < tester.widgetList(faces).length; i++) {
      expect(
        tester.getSize(faces.at(i)),
        const Size(_Slot.extent, _Slot.extent),
        reason: 'the material does not fill its slot',
      );
    }
  });
}

/// The slot's own constant, restated here so the test fails if it moves without
/// anybody meaning it to.
class _Slot {
  static const extent = 44.0;
}
