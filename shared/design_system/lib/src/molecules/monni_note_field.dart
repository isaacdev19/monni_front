import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// Free text row of a form card: a label and a borderless field (Figma
/// "Nota").
class MonniNoteField extends StatelessWidget {
  /// Creates the field.
  const MonniNoteField({
    required this.label,
    required this.placeholder,
    required this.controller,
    this.maxLength,
    super.key,
  });

  /// Text on top, e.g. "Nota".
  final String label;

  /// Shown while empty.
  final String placeholder;

  /// Holds the text.
  final TextEditingController controller;

  /// Longest text allowed, in characters. No counter is shown.
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: MonniTypography.captionMd.copyWith(
              color: colors.text.secondary,
            ),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            maxLength: maxLength,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            style: MonniTypography.captionMd.copyWith(
              color: colors.text.primary,
            ),
            cursorColor: colors.brand.green,
            decoration: InputDecoration.collapsed(
              hintText: placeholder,
              hintStyle: MonniTypography.bodyMd.copyWith(
                color: colors.text.placeholder,
              ),
            ).copyWith(counterText: ''),
          ),
        ],
      ),
    );
  }
}
