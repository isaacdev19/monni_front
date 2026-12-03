import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:monni_categories/src/domain/category.dart';
import 'package:monni_categories/src/ui/category_visual.dart';

/// Opens the sheet with every category in [categories] and returns the one
/// the user taps, or null if they close it. The one with [selectedId]
/// shows its check. Used by «Registrar» and by the fixed expense form.
Future<Category?> showCategorySheet(
  BuildContext context, {
  required String title,
  required List<Category> categories,
  required String? selectedId,
}) => showModalBottomSheet<Category>(
  context: context,
  // Above the app shell, so the bottom nav does not cover the sheet.
  useRootNavigator: true,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.8,
    ),
    child: MonniBottomSheet(
      title: title,
      child: GridView(
        shrinkWrap: true,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisSpacing: 12,
          crossAxisSpacing: 8,
          // Tile, label and padding of a category option, plus its border.
          mainAxisExtent: 86,
        ),
        // Room for the check badge, which sticks out of the top row.
        padding: const EdgeInsets.only(top: 8, right: 6),
        children: [
          for (final category in categories)
            MonniCategoryOption(
              label: category.name,
              glyph: category.icon.glyph,
              tone: category.icon.tone,
              selected: category.id == selectedId,
              onTap: () => Navigator.of(context).pop(category),
            ),
        ],
      ),
    ),
  ),
);
