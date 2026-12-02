import 'package:design_system/src/atoms/monni_primary_button.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:design_system/src/organisms/monni_bottom_sheet.dart';
import 'package:flutter/material.dart';

/// Bottom sheet that asks before something the user may regret, such as
/// leaving with unsaved changes: a title, a message, the green confirm
/// button and a text action to stay.
///
/// [show] opens it and answers true when the user confirms.
class MonniConfirmSheet extends StatelessWidget {
  /// Creates the sheet.
  const MonniConfirmSheet({
    required this.title,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.onConfirm,
    required this.onCancel,
    this.message,
    super.key,
  });

  /// Opens the sheet over everything and answers whether the user
  /// confirmed; closing it any other way is a no.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String confirmLabel,
    required String cancelLabel,
    String? message,
  }) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => MonniConfirmSheet(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        onConfirm: () => Navigator.of(sheetContext).pop(true),
        onCancel: () => Navigator.of(sheetContext).pop(false),
      ),
    );
    return confirmed ?? false;
  }

  /// The question, e.g. «¿Descartar los cambios?».
  final String title;

  /// More detail under the title. Optional.
  final String? message;

  /// Text of the green button, e.g. «Descartar».
  final String confirmLabel;

  /// Text of the action that stays, e.g. «Seguir editando».
  final String cancelLabel;

  /// Called by the green button.
  final VoidCallback onConfirm;

  /// Called by the text action.
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final detail = message;
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: MonniBottomSheet(
        title: title,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (detail != null) ...[
              Text(
                detail,
                style: MonniTypography.bodyLg.copyWith(
                  color: colors.text.secondary,
                ),
              ),
              const SizedBox(height: 20),
            ],
            MonniPrimaryButton(label: confirmLabel, onPressed: onConfirm),
            const SizedBox(height: 4),
            Semantics(
              button: true,
              label: cancelLabel,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onCancel,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    cancelLabel,
                    textAlign: TextAlign.center,
                    style: MonniTypography.labelMd.copyWith(
                      fontSize: 13,
                      color: colors.brand.green,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
