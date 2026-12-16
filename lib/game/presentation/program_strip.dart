import 'package:flutter/material.dart';

import '../../l10n/labels.dart';
import '../../theme/command_glyph.dart';
import '../../theme/courier_colors.dart';
import '../../theme/courier_theme.dart';
import '../../theme/focus_ring.dart';
import '../../theme/material_surface.dart';
import '../../theme/tactile_press.dart';
import '../domain/command.dart';
import '../domain/program.dart';

/// One row of instruction slots for a program section.
///
/// Every slot the level allows is drawn, including the empty ones, so the hard
/// instruction limit is visible before the player starts filling it in.
class ProgramStrip extends StatelessWidget {
  const ProgramStrip({
    required this.section,
    required this.title,
    required this.commands,
    required this.limit,
    required this.activeInstruction,
    required this.failedInstruction,
    required this.selected,
    required this.canEdit,
    required this.onSelect,
    required this.onEditSlot,
    this.selectable = false,
    super.key,
  });

  final ProgramSection section;
  final String title;
  final List<RobotCommand> commands;
  final int limit;
  final InstructionAddress? activeInstruction;
  final InstructionAddress? failedInstruction;
  final bool selected;
  final bool canEdit;
  final VoidCallback onSelect;
  final ValueChanged<int> onEditSlot;

  /// Whether this strip is one of several the player picks between.
  ///
  /// A container exists here to say "this row is the one you are editing", so
  /// on a level with a single MAIN row there is nothing for it to say and it
  /// goes. That was a maple panel with its own rim and shadow wrapped around
  /// slots that already carry a border each -- three edges deep, for a row
  /// that is never in question.
  final bool selectable;

  /// The line height, in ems, of the row's name where nastaliq sets it: the
  /// tallest the name can stand, with the count under it, beside one row of
  /// 44 dp slots without making the row taller. At the face's own 2.5 em the
  /// row grew 7 dp. The tail of "مرکزی" keeps a dp off the count here; at 1.75
  /// it touched it at 130% text.
  static const _nameLineHeight = 1.95;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    final text = courierText(context);
    final count = '${commands.length}/$limit';
    final labelStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
      color: selected ? colors.accent : colors.textSecondary,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.2,
    );

    return Semantics(
      container: true,
      selected: selected,
      // The row's name in a sentence, not [title]: that is the short label
      // drawn beside the slots, "MAIN" or "P1", and it was spoken as
      // "MAIN program" in every language.
      label: text.programSlotsUsed(
        text.section(section),
        commands.length,
        limit,
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onSelect,
        child: AnimatedSlide(
          // The selected row's lift is displacement, which the platform's
          // "remove animations" setting removes: the row lifts at once.
          duration: MediaQuery.maybeDisableAnimationsOf(context) ?? false
              ? Duration.zero
              : const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          offset: selected ? const Offset(0, -0.012) : Offset.zero,
          child: _Backing(
            selectable: selectable,
            selected: selected,
            onSelect: onSelect,
            child: Row(
              // The label names the block, so it sits at the top of it. Centred
              // against three wrapped rows it lands beside the second one and
              // reads as a label for that row.
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 62,
                  // The end inset is the gap between the label and the first
                  // slot. Without it a name scaled to the full 62 points ends
                  // flush against slot one and reads as touching it.
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // The name is here to tell this row from P1. On a level
                        // with one row there is nothing to tell it from, so it
                        // goes -- the same reason the panel around it goes (see
                        // [selectable]). What stays is the count, which is what
                        // a player filling slots actually reads.
                        if (selectable)
                          // Scaled down rather than wrapped. Sixty-two points
                          // holds "MAIN" and not "ОСНОВНАЯ", which broke after
                          // "ОСНОВН" -- not a shorter label, a damaged one --
                          // and "PRINCIPAL" in Spanish and Portuguese is longer
                          // still. A name one step smaller is still a name.
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              title,
                              maxLines: 1,
                              style: labelStyle,
                              strutStyle: CourierTheme.oneLine(
                                labelStyle,
                                _nameLineHeight,
                              ),
                            ),
                          ),
                        Text(count, maxLines: 1, style: labelStyle),
                      ],
                    ),
                  ),
                ),
                // Wrapped, not scrolled.
                //
                // It was one horizontally scrolling row, which fits five slots
                // on a 390 dp phone. A level with eleven of them showed six and
                // cut the sixth in half against the console's frame, and a
                // program you cannot see is a program you cannot reason about
                // -- which is the whole activity here. Slots below the fold are
                // worse than a taller console.
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var index = 0; index < limit; index++)
                        Builder(
                          builder: (context) {
                            final address = InstructionAddress(
                              section: section,
                              index: index,
                            );
                            return _Slot(
                              index: index,
                              command: index < commands.length
                                  ? commands[index]
                                  : null,
                              active: activeInstruction == address,
                              failed: failedInstruction == address,
                              canEdit: canEdit,
                              onTap: index < commands.length
                                  ? () => onEditSlot(index)
                                  : onSelect,
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Puts a strip in a container only when it has a neighbour to be told apart
/// from, and then the quietest one the app has.
class _Backing extends StatelessWidget {
  const _Backing({
    required this.selectable,
    required this.selected,
    required this.onSelect,
    required this.child,
  });

  final bool selectable;
  final bool selected;
  final VoidCallback onSelect;
  final Widget child;

  static const _padding = EdgeInsets.fromLTRB(10, 8, 10, 8);

  @override
  Widget build(BuildContext context) {
    if (!selectable) {
      return Padding(padding: _padding, child: child);
    }
    return _RowSelect(
      onSelect: onSelect,
      child: CourierQuietPanel(
        radius: 10,
        selected: selected,
        padding: _padding,
        child: child,
      ),
    );
  }
}

/// Makes a program row a key of its own where there is more than one row: Tab
/// reaches it, and Enter or Space selects it (D-069).
///
/// A click on a row's empty slots selects it, so an empty slot is not a Tab
/// stop: on a level with one row it does nothing, and on a level with two it
/// does what this does. A filled slot still is, because it opens its editor.
///
/// The ring is drawn inside the row's panel rather than outside it. The first
/// row stands at the very top of the console's scrolling part, which clips,
/// and a ring cut off along its top would say the row ends there.
class _RowSelect extends StatefulWidget {
  const _RowSelect({required this.onSelect, required this.child});

  final VoidCallback onSelect;
  final Widget child;

  @override
  State<_RowSelect> createState() => _RowSelectState();
}

class _RowSelectState extends State<_RowSelect> {
  final _node = FocusNode(debugLabel: 'program row');

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CourierFocusRing(
      // Its own focus only. The row holds slots that are keys themselves, and
      // a ring for anything focused inside it would draw two rings at once.
      node: _node,
      radius: 10,
      // Two dp in from the row's own edge and two clear of its slots, so the
      // two lines read as an edge and a ring rather than as one thick border.
      outset: -6,
      child: FocusableActionDetector(
        focusNode: _node,
        // The row's own semantics already say what it is and whether it is
        // the one selected.
        includeFocusSemantics: false,
        // Both intents, as an ink well takes both: Space and Enter send
        // ActivateIntent on the desktop platforms, but in a browser -- the
        // Chrome extension, where the keyboard is -- Flutter sends Enter as
        // ButtonActivateIntent, and a row that took only the first answered
        // Space alone.
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onSelect();
              return null;
            },
          ),
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) {
              widget.onSelect();
              return null;
            },
          ),
        },
        child: widget.child,
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.index,
    required this.command,
    required this.active,
    required this.failed,
    required this.canEdit,
    required this.onTap,
  });

  final int index;
  final RobotCommand? command;
  final bool active;
  final bool failed;
  final bool canEdit;
  final VoidCallback onTap;

  /// What one slot occupies, filled or empty.
  ///
  /// The row must not change width as the player fills it, so the size belongs
  /// to the slot rather than to whatever is drawn inside it. Also the touch
  /// target, which is why it is 44.
  static const extent = 44.0;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    final text = courierText(context);
    final slotCommand = command;

    late final Color foreground;
    late final CourierSurfaceTone tone;
    if (failed) {
      // The light ink, as on the accent face: the danger face is saturated red
      // now, and red on red was legible only while the face was pink.
      foreground = colors.onAccent;
      tone = CourierSurfaceTone.danger;
    } else if (active) {
      foreground = colors.onAccent;
      tone = CourierSurfaceTone.accent;
    } else if (slotCommand == null) {
      foreground = colors.textSecondary;
      tone = CourierSurfaceTone.recessed;
    } else {
      foreground = colors.textPrimary;
      tone = CourierSurfaceTone.maple;
    }

    return Semantics(
      button: slotCommand != null,
      label: _slotLabel(text, index, slotCommand, active, failed),
      child: Tooltip(
        message: slotCommand == null
            ? text.slotEmptyTooltip(index + 1)
            : failed
            ? text.slotStoppedHere(text.command(slotCommand))
            : text.command(slotCommand),
        child: slotCommand == null
            ? TactilePress(
                enabled: canEdit,
                child: InkWell(
                  onTap: canEdit ? onTap : null,
                  // Not a Tab stop: its tap selects its row, which the row
                  // does itself from the keyboard (see [_RowSelect]).
                  canRequestFocus: false,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: extent,
                    height: extent,
                    decoration: BoxDecoration(
                      // Opaque, and the lightest tone the console's face
                      // reaches. It was a 24% wash, so each slot showed
                      // whatever part of the console's diagonal gradient
                      // happened to be behind it and the row got steadily
                      // darker left to right -- five identical empty slots that
                      // were not the same colour as each other.
                      color: colors.chromeFaceHighlight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: colors.slotEmpty, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${index + 1}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              )
            // The outer box is the same as an empty slot's, and the
            // material lays itself out inside it. It used to be the other way
            // round -- a 44 px child with the surface's rim added around it --
            // so a filled slot came out 50 px, the strip grew as the player
            // filled it, and the last slot walked off the end of the row.
            : SizedBox.square(
                dimension: extent,
                child: CourierPressSurface(
                  enabled: canEdit,
                  tone: tone,
                  radius: 8,
                  // The same edge as the empty slot beside it: a 1.5 line in
                  // the slot tan, not a band of iron. These are the steps of a
                  // program, not keys, and given the iron edge a finished row
                  // of them looked like ten buttons nobody can press.
                  hairline: true,
                  rimWidth: 1.5,
                  quiet: true,
                  selected: active,
                  seed: index,
                  child: InkWell(
                    onTap: canEdit ? onTap : null,
                    focusColor: Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CommandGlyph(
                          command: slotCommand,
                          color: foreground,
                          size: 22,
                        ),
                        Positioned(
                          top: 1,
                          left: 4,
                          child: Text(
                            '${index + 1}',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  fontSize: 9,
                                  height: 1,
                                  color: foreground.withValues(alpha: 0.75),
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        if (failed)
                          Positioned(
                            right: 2,
                            bottom: 1,
                            child: Icon(
                              Icons.priority_high,
                              size: 12,
                              color: colors.danger,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// What a screen reader is told about one slot.
///
/// Built by wrapping rather than by gluing fragments on the end: "running now"
/// is a clause, and a language that puts its clauses elsewhere in the sentence
/// cannot express that as a suffix.
String _slotLabel(
  AppLocalizations text,
  int index,
  RobotCommand? command,
  bool active,
  bool failed,
) {
  if (command == null) {
    return text.slotEmpty(index + 1);
  }
  final base = text.slotWithCommand(index + 1, text.command(command));
  if (active) {
    return text.slotRunningNow(base);
  }
  if (failed) {
    return text.slotFailedHere(base);
  }
  return base;
}
