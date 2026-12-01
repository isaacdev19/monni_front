import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/widgets.dart';

/// Section heading with an optional green action on the right, such as
/// "Ver todos" (Figma "Section title").
class MonniSectionTitle extends StatelessWidget {
  /// Creates the heading. The action shows only with [actionLabel].
  const MonniSectionTitle({
    required this.title,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  /// Heading text, e.g. "Últimos movimientos".
  final String title;

  /// Action text, e.g. "Ver todos". Null hides the action.
  final String? actionLabel;

  /// Called when the action is tapped.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final action = actionLabel;
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MonniTypography.headingSection.copyWith(
                color: colors.text.primary,
              ),
            ),
          ),
        ),
        if (action != null) ...[
          const SizedBox(width: 12),
          Semantics(
            button: true,
            enabled: onAction != null,
            label: action,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  action,
                  style: MonniTypography.linkMd.copyWith(
                    color: colors.brand.green,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
