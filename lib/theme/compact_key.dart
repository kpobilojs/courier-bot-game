import 'package:flutter/material.dart';

import 'courier_colors.dart';
import 'material_surface.dart';

/// A compact maple key with a label: the construction of the console's clear
/// key, for an answer under a sentence.
///
/// The review invitation's two keys (D-052) and the consent card's two
/// (D-071) are built on it. Maple, never blue: blue is the one primary action
/// on a screen, and neither place is where that is.
class CourierCompactKey extends StatelessWidget {
  const CourierCompactKey({
    required this.label,
    required this.onTap,
    this.icon,
    this.hint,
    this.focusNode,
    super.key,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final String? hint;

  /// For a screen that has to know where the keyboard is when the key is
  /// pressed.
  final FocusNode? focusNode;

  /// The touch floor, and no more: these sit under a sentence, not on the run
  /// bar, and must not read as heavier than the screen's primary action.
  static const height = 44.0;

  @override
  Widget build(BuildContext context) {
    final colors = CourierColors.of(context);
    return Semantics(
      button: true,
      label: label,
      hint: hint,
      // Given here as well, because excluding the ink's own semantics also
      // excludes its tap, and a button a screen reader cannot press is a label.
      onTap: onTap,
      excludeSemantics: true,
      child: CourierPressSurface(
        radius: 8,
        rimWidth: 3,
        quiet: true,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onTap,
            focusNode: focusNode,
            focusColor: Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: height),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 18, color: colors.textPrimary),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
