import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:l10n/l10n.dart';

/// The three steps shown once, on the first launch: welcome, how it works
/// and credit cards (Figma 55:1984, 55:1997 and 55:2024).
///
/// There is no way to skip them. The system back goes to the previous step,
/// and on the first one it leaves the app.
class FirstUseScreen extends StatefulWidget {
  /// Creates the screen on the first step.
  const FirstUseScreen({required this.onFinished, super.key});

  /// Called once, when the user finishes the last step.
  final VoidCallback onFinished;

  @override
  State<FirstUseScreen> createState() => _FirstUseScreenState();
}

class _FirstUseScreenState extends State<FirstUseScreen> {
  static const int _steps = 3;

  int _step = 0;
  bool _finished = false;

  void _goTo(int step) => setState(() => _step = step);

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onFinished();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final step = _step;
    final (content, button) = switch (step) {
      0 => (const _Welcome(), l10n.settingsFirstUseStart),
      1 => (const _HowItWorks(), l10n.settingsFirstUseNext),
      _ => (const _CreditCards(), l10n.settingsFirstUseFinish),
    };
    return PopScope(
      canPop: step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(step - 1);
      },
      child: Scaffold(
        body: SafeArea(
          minimum: const EdgeInsets.fromLTRB(24, 0, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    // Each step starts at its top.
                    key: ValueKey(step),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: content,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                heightFactor: 1,
                child: MonniPageDots(
                  count: _steps,
                  current: step,
                  semanticLabel: l10n.settingsFirstUseProgressSemantic(
                    step + 1,
                    _steps,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              MonniPrimaryButton(
                label: button,
                // `step` is the one on screen: two taps in the same frame
                // advance once.
                onPressed: step == _steps - 1 ? _finish : () => _goTo(step + 1),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 16,
      children: [
        MonniBrandMark.round(name: l10n.appTitle),
        _Title(l10n.settingsFirstUseWelcomeTitle, textAlign: TextAlign.center),
        _Description(
          l10n.settingsFirstUseWelcomeDescription,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _HowItWorks extends StatelessWidget {
  const _HowItWorks();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _TopStep(
      children: [
        _Title(l10n.settingsFirstUseHowTitle),
        MonniStepCard(
          number: 1,
          tone: MonniCategoryTone.blue,
          title: l10n.settingsFirstUseHowRegisterTitle,
          description: l10n.settingsFirstUseHowRegisterDescription,
        ),
        MonniStepCard(
          number: 2,
          tone: MonniCategoryTone.yellow,
          title: l10n.settingsFirstUseHowLimitTitle,
          description: l10n.settingsFirstUseHowLimitDescription,
        ),
        MonniStepCard(
          number: 3,
          tone: MonniCategoryTone.mint,
          title: l10n.settingsFirstUseHowFixedTitle,
          description: l10n.settingsFirstUseHowFixedDescription,
        ),
      ],
    );
  }
}

class _CreditCards extends StatelessWidget {
  const _CreditCards();

  /// Example purchase, as in Figma.
  static const Money _purchase = Money(200000);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _TopStep(
      children: [
        _Title(l10n.settingsFirstUseCardTitle),
        _Description(l10n.settingsFirstUseCardDescription),
        MonniExampleRow(
          variant: MonniExampleVariant.yes,
          title: l10n.settingsFirstUseCardDoTitle(
            const MoneyFormat().format(_purchase),
          ),
          description: l10n.settingsFirstUseCardDoDescription,
          semanticLabel: l10n.settingsFirstUseDoSemantic,
        ),
        MonniExampleRow(
          variant: MonniExampleVariant.no,
          title: l10n.settingsFirstUseCardDontTitle,
          description: l10n.settingsFirstUseCardDontDescription,
          semanticLabel: l10n.settingsFirstUseDontSemantic,
        ),
      ],
    );
  }
}

/// A step whose content starts at the top.
class _TopStep extends StatelessWidget {
  const _TopStep({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 40),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: children,
    ),
  );
}

class _Title extends StatelessWidget {
  const _Title(this.text, {this.textAlign});

  final String text;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      textAlign: textAlign,
      style: MonniTypography.headingPage.copyWith(
        height: 1.3,
        color: MonniColors.of(context).text.primary,
      ),
    ),
  );
}

class _Description extends StatelessWidget {
  const _Description(this.text, {this.textAlign});

  final String text;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: textAlign,
    style: MonniTypography.bodyXl.copyWith(
      color: MonniColors.of(context).text.secondary,
    ),
  );
}
