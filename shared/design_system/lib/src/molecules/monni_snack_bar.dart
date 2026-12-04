import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// Dark bar with a message and an optional action, e.g. «Movimiento
/// eliminado · Deshacer» (Figma «Snackbar · Deshacer», 53:2081).
///
/// [show] puts it in a floating [SnackBar] over the bottom nav. The widget
/// alone is the content, for the catalog and tests.
class MonniSnackBar extends StatelessWidget {
  /// Creates the bar.
  const MonniSnackBar({
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'actionLabel and onAction go together.',
       );

  /// How long [show] keeps it on screen by default.
  static const Duration defaultDuration = Duration(seconds: 5);

  /// Shows a bar with [message] and, if given, the action [actionLabel] on
  /// [messenger], replacing the one on screen. Tapping the action hides the
  /// bar and calls [onAction].
  static void show(
    ScaffoldMessengerState messenger, {
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = defaultDuration,
  }) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: MonniSnackBar(
            message: message,
            actionLabel: actionLabel,
            onAction: onAction == null
                ? null
                : () {
                    messenger.hideCurrentSnackBar(
                      reason: SnackBarClosedReason.action,
                    );
                    onAction();
                  },
          ),
          duration: duration,
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.transparent,
          elevation: 0,
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.fromLTRB(22, 0, 22, 14),
        ),
      );
  }

  /// What happened, e.g. «Movimiento eliminado».
  final String message;

  /// Text of the action, e.g. «Deshacer». Null shows no action.
  final String? actionLabel;

  /// Called when the action is tapped.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final label = actionLabel;
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.only(left: 18),
      decoration: BoxDecoration(
        color: colors.text.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(0, 12, label == null ? 18 : 8, 12),
              child: Text(
                message,
                style: MonniTypography.bodyLg.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.text.inverse,
                ),
              ),
            ),
          ),
          if (label != null)
            // Its own node: inside a SnackBar it would merge into the
            // message and screen readers would not offer it as a button.
            Semantics(
              container: true,
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onAction,
                child: ConstrainedBox(
                  // The whole height of the bar is the touch target.
                  constraints: const BoxConstraints(
                    minHeight: 44,
                    minWidth: 48,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        label,
                        style: MonniTypography.bodyLg.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.chart.onGreen,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
