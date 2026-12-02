import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// Centered dialog that asks before something that cannot be taken back,
/// such as deleting a fixed expense (Figma «Diálogo · Eliminar gasto fijo»,
/// 51:1765): a title, a message and two equal buttons, cancel on the left.
///
/// [show] opens it and answers true when the user confirms.
class MonniConfirmDialog extends StatelessWidget {
  /// Creates the dialog.
  const MonniConfirmDialog({
    required this.title,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.onConfirm,
    required this.onCancel,
    this.message,
    this.destructive = true,
    super.key,
  });

  /// Opacity of the scrim behind the dialog.
  static const double scrimOpacity = 0.38;

  /// Opens the dialog over everything and answers whether the user
  /// confirmed; closing it any other way is a no.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String confirmLabel,
    required String cancelLabel,
    String? message,
    bool destructive = true,
  }) async {
    final colors = MonniColors.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: colors.bg.scrim.withValues(alpha: scrimOpacity),
      builder: (dialogContext) => MonniConfirmDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        destructive: destructive,
        onConfirm: () => Navigator.of(dialogContext).pop(true),
        onCancel: () => Navigator.of(dialogContext).pop(false),
      ),
    );
    return confirmed ?? false;
  }

  /// The question, e.g. «¿Eliminar este gasto fijo?».
  final String title;

  /// More detail under the title. Optional.
  final String? message;

  /// Text of the confirm button, e.g. «Eliminar».
  final String confirmLabel;

  /// Text of the cancel button, e.g. «Cancelar».
  final String cancelLabel;

  /// Called by the confirm button.
  final VoidCallback onConfirm;

  /// Called by the cancel button.
  final VoidCallback onCancel;

  /// Paints the confirm button dark red, for actions that remove
  /// something. Green otherwise.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final detail = message;
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Material(
              color: colors.bg.app,
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: MonniTypography.headingSection.copyWith(
                          fontSize: 18,
                          color: colors.text.primary,
                        ),
                      ),
                    ),
                    if (detail != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        detail,
                        style: MonniTypography.bodyLg.copyWith(
                          color: colors.text.secondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _DialogButton(
                              label: cancelLabel,
                              fill: colors.bg.sunken,
                              textColor: colors.text.primary,
                              onTap: onCancel,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _DialogButton(
                              label: confirmLabel,
                              fill: destructive
                                  ? colors.status.dangerText
                                  : colors.brand.green,
                              textColor: colors.text.inverse,
                              onTap: onConfirm,
                            ),
                          ),
                        ],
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

class _DialogButton extends StatelessWidget {
  const _DialogButton({
    required this.label,
    required this.fill,
    required this.textColor,
    required this.onTap,
  });

  final String label;
  final Color fill;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: fill,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
              child: Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: MonniTypography.labelMd.copyWith(
                    fontSize: 13,
                    color: textColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
