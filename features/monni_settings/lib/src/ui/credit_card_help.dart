import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';

/// Opens the sheet that explains how to register credit card purchases
/// (Figma 55:2046). Completes when it closes.
Future<void> showCreditCardHelp(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      // As tall as its text needs, also with large fonts.
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CreditCardHelpSheet(),
    );

class _CreditCardHelpSheet extends StatelessWidget {
  const _CreditCardHelpSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: l10n.settingsCreditCardHelpTitle,
      child: MonniBottomSheet(
        title: l10n.settingsCreditCardHelpTitle,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.settingsCreditCardHelpDescription,
                style: MonniTypography.bodyLg.copyWith(
                  color: MonniColors.of(context).text.secondary,
                ),
              ),
              const SizedBox(height: 20),
              MonniPrimaryButton(
                label: l10n.settingsCreditCardHelpDone,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
