import 'package:design_system/src/atoms/monni_category_tile.dart';
import 'package:design_system/src/atoms/monni_icon.dart';
import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_fitted_text.dart';
import 'package:design_system/src/foundations/monni_shadow_theme.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// Where a fixed expense stands this month. Each one changes the detail
/// line and the action of a [MonniFixedCard].
enum MonniFixedCardStatus {
  /// Due later this month: gray detail, «Marcar pagado».
  pending,

  /// Due today: dark, bold detail, «Marcar pagado».
  dueToday,

  /// Past its day and not paid: dark red, bold detail, «Marcar pagado».
  /// The detail text itself says so («Venció el …»), not only the color.
  overdue,

  /// Paid this month: the «Pagado» label and «Deshacer».
  paid,
}

/// Card of a fixed expense (Figma "Fixed card", 9:217): category tile,
/// name, when it is due or was paid, the amount and its action.
///
/// Screen readers hear the card as one sentence (name, status, detail and
/// amount) and the actions as separate buttons. With [onTap], a tap on the
/// card outside its action calls it (e.g. to edit the expense), and screen
/// readers hear that sentence as a button with [tapSemanticHint].
class MonniFixedCard extends StatelessWidget {
  /// Creates the card.
  const MonniFixedCard({
    required this.name,
    required this.glyph,
    required this.tone,
    required this.detail,
    required this.amount,
    required this.status,
    required this.markPaidLabel,
    required this.paidLabel,
    required this.undoLabel,
    this.onMarkPaid,
    this.onUndo,
    this.statusSemanticLabel,
    this.markPaidSemanticLabel,
    this.undoSemanticLabel,
    this.onTap,
    this.tapSemanticHint,
    super.key,
  });

  /// Name of the expense, e.g. «Arriendo». Wraps when long.
  final String name;

  /// Icon of its category.
  final MonniIconGlyph glyph;

  /// Color of its category.
  final MonniCategoryTone tone;

  /// When it is due or was paid, e.g. «Vence el 12 de noviembre». Already
  /// written by the caller.
  final String detail;

  /// Amount, already formatted, e.g. «$ 142.300». Never cut: it shrinks.
  final String amount;

  /// Where it stands this month.
  final MonniFixedCardStatus status;

  /// Text of the action while not paid, e.g. «Marcar pagado».
  final String markPaidLabel;

  /// Text of the label once paid, e.g. «Pagado».
  final String paidLabel;

  /// Text of the action that takes the payment back, e.g. «Deshacer».
  final String undoLabel;

  /// Called by «Marcar pagado». `null` disables it, e.g. while saving.
  final VoidCallback? onMarkPaid;

  /// Called by «Deshacer». `null` disables it.
  final VoidCallback? onUndo;

  /// Status word screen readers hear after the name, e.g. «Vencido».
  /// Optional.
  final String? statusSemanticLabel;

  /// What screen readers hear for «Marcar pagado», e.g. «Marcar pagado:
  /// Arriendo». Defaults to [markPaidLabel].
  final String? markPaidSemanticLabel;

  /// What screen readers hear for «Deshacer», e.g. «Deshacer pago:
  /// Arriendo». Defaults to [undoLabel].
  final String? undoSemanticLabel;

  /// Called by a tap on the card outside its action. `null` makes the card
  /// static.
  final VoidCallback? onTap;

  /// What screen readers say the tap does, e.g. «Editar». Optional.
  final String? tapSemanticHint;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final spoken = [name, ?statusSemanticLabel, detail, amount].join(', ');
    final card = Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: colors.bg.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border.card),
        boxShadow: MonniShadowTheme.of(context).card,
      ),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: MonniCategoryTile(glyph: glyph, tone: tone),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    label: spoken,
                    button: onTap != null,
                    hint: onTap == null ? null : tapSemanticHint,
                    onTap: onTap,
                    excludeSemantics: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          name,
                          style: MonniTypography.titleItem.copyWith(
                            color: colors.text.primary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(detail, style: _detailStyle(colors)),
                        const SizedBox(height: 8),
                        MonniFittedText(
                          amount,
                          style: MonniTypography.amountItem.copyWith(
                            color: colors.text.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  _actions(colors),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return card;
    // The action inside wins its own taps; the rest of the card is ours.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: card,
    );
  }

  TextStyle _detailStyle(MonniColors colors) => switch (status) {
    MonniFixedCardStatus.pending || MonniFixedCardStatus.paid =>
      MonniTypography.bodySm.copyWith(color: colors.text.secondary),
    MonniFixedCardStatus.dueToday => MonniTypography.labelMd.copyWith(
      color: colors.text.primary,
    ),
    MonniFixedCardStatus.overdue => MonniTypography.labelMd.copyWith(
      color: colors.status.dangerText,
    ),
  };

  Widget _actions(MonniColors colors) {
    if (status != MonniFixedCardStatus.paid) {
      return _Pill.markPaid(
        label: markPaidLabel,
        semanticLabel: markPaidSemanticLabel ?? markPaidLabel,
        onTap: onMarkPaid,
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // The card already says it is paid; the label is only visual.
        ExcludeSemantics(child: _Pill.paid(label: paidLabel)),
        _Pill.undo(
          label: undoLabel,
          semanticLabel: undoSemanticLabel ?? undoLabel,
          onTap: onUndo,
        ),
      ],
    );
  }
}

enum _PillKind { markPaid, paid, undo }

/// The green pill («Marcar pagado», «Pagado») or the outlined «Deshacer».
class _Pill extends StatelessWidget {
  const _Pill.markPaid({
    required this.label,
    required String this.semanticLabel,
    required this.onTap,
  }) : kind = _PillKind.markPaid;

  const _Pill.paid({required this.label})
    : kind = _PillKind.paid,
      semanticLabel = null,
      onTap = null;

  const _Pill.undo({
    required this.label,
    required String this.semanticLabel,
    required this.onTap,
  }) : kind = _PillKind.undo;

  final _PillKind kind;
  final String label;
  final String? semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    final green = kind != _PillKind.undo;
    final content = Container(
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: green ? colors.tone.green.bg : null,
        borderRadius: BorderRadius.circular(9),
        border: green ? null : Border.all(color: colors.border.control),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (green) ...[
            MonniIcon(
              MonniIconGlyph.check,
              size: 14,
              color: colors.brand.green,
            ),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              style: green
                  ? MonniTypography.labelStrongXs.copyWith(
                      color: colors.brand.green,
                    )
                  : MonniTypography.labelMd.copyWith(color: colors.text.icon),
            ),
          ),
        ],
      ),
    );
    if (kind == _PillKind.paid) return content;
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Opacity(opacity: enabled ? 1 : 0.45, child: content),
      ),
    );
  }
}
