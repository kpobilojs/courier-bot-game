import 'package:flutter/material.dart';

import '../l10n/labels.dart';
import '../theme/compact_key.dart';
import '../theme/courier_colors.dart';
import '../theme/courier_theme.dart';
import '../theme/material_surface.dart';

/// The review invitation as the player sees it (D-052): one sentence and two
/// keys, in a quiet panel at the top of the console's scrolling part.
///
/// Not a dialog, a sheet or a banner, because nothing about it may stand
/// between the player and the game. It covers no control, takes no focus and
/// needs no answer: Next, Done and the back arrow all work with it showing,
/// and editing the program puts the level back and the invitation away.
///
/// Neither key is blue. Blue is the one primary action on the screen, and on a
/// solved level that is Next (`docs/UI_MATERIAL_SYSTEM.md`).
class ReviewInvitationPrompt extends StatefulWidget {
  const ReviewInvitationPrompt({
    required this.onRate,
    required this.onDismiss,
    super.key,
  });

  final VoidCallback onRate;
  final VoidCallback onDismiss;

  @override
  State<ReviewInvitationPrompt> createState() => _ReviewInvitationPromptState();
}

class _ReviewInvitationPromptState extends State<ReviewInvitationPrompt> {
  @override
  void initState() {
    super.initState();
    // The console may have been scrolled down to the command keys to finish
    // the level, and this arrives at the top of it. Brought into view once,
    // when it appears, and never again: a scroll the player makes afterwards
    // is theirs.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      Scrollable.ensureVisible(
        context,
        duration: still ? Duration.zero : const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = courierText(context);
    final colors = CourierColors.of(context);
    return CourierQuietPanel(
      radius: 10,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            text.reviewInvite,
            // 1.35, the console's paragraph spacing -- except in Urdu, where
            // the theme has left the line height to nastaliq, which needs
            // about 2.5 em. Held to 1.35, the second line's ascenders ran up
            // through "Courier Bot" on the first.
            style: CourierTheme.lineHeight(
              Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.textPrimary),
              1.35,
            ),
          ),
          const SizedBox(height: 10),
          // A wrap, not a row: at 360 dp and a large text scale the two labels
          // in the longer languages do not fit side by side, and a key whose
          // label is cut off is worse than a key on the next line.
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              CourierCompactKey(
                label: text.reviewInviteDismiss,
                onTap: widget.onDismiss,
              ),
              CourierCompactKey(
                label: text.reviewInviteRate,
                // The arrow out of the box says "this leaves the game" to
                // everybody; the hint says it to a screen reader.
                icon: Icons.open_in_new,
                hint: text.reviewInviteRateHint,
                onTap: widget.onRate,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
