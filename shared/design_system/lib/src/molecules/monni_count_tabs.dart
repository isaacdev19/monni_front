import 'package:design_system/src/foundations/monni_colors.dart';
import 'package:design_system/src/foundations/monni_shadow_theme.dart';
import 'package:design_system/src/foundations/monni_typography.dart';
import 'package:flutter/material.dart';

/// One tab of [MonniCountTabs]: its label and how many items it holds.
final class MonniCountTab {
  /// Creates the tab.
  const MonniCountTab({required this.label, required this.count})
    : assert(count >= 0, 'A count is never negative.');

  /// Text, e.g. «Pendientes».
  final String label;

  /// How many items it holds. Shown as «99+» from 100 on.
  final int count;
}

/// Tabs with a counter, on a sunken track (Figma «Pestañas» on Gastos
/// fijos, 50:1266). Same look as `MonniSegmentedControl`, without icons.
///
/// Screen readers hear «Pendientes, 4», with the real count even past 99.
class MonniCountTabs extends StatelessWidget {
  /// Creates the tabs.
  const MonniCountTabs({
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    super.key,
  });

  /// Largest count shown as a number; more reads «99+».
  static const int maxShownCount = 99;

  /// Height of a tab.
  static const double tabHeight = 42;

  /// The tabs, left to right. At least two.
  final List<MonniCountTab> tabs;

  /// Index of the selected tab.
  final int selectedIndex;

  /// Called with the index of the tapped tab.
  final ValueChanged<int> onChanged;

  /// What the counter shows for [count].
  static String countText(int count) =>
      count > maxShownCount ? '$maxShownCount+' : '$count';

  @override
  Widget build(BuildContext context) {
    assert(tabs.length >= 2, 'MonniCountTabs needs 2+ tabs.');
    assert(
      selectedIndex >= 0 && selectedIndex < tabs.length,
      'selectedIndex out of range.',
    );
    final colors = MonniColors.of(context);
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: colors.bg.sunken,
        borderRadius: BorderRadius.circular(17),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, tab) in tabs.indexed) ...[
              if (index > 0) const SizedBox(width: 5),
              Expanded(
                child: _Tab(
                  tab: tab,
                  selected: index == selectedIndex,
                  onTap: () => onChanged(index),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.tab, required this.selected, required this.onTap});

  final MonniCountTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: '${tab.label}, ${tab.count}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          constraints: const BoxConstraints(
            minHeight: MonniCountTabs.tabHeight,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? colors.bg.surface : null,
            borderRadius: BorderRadius.circular(13),
            boxShadow: selected ? MonniShadowTheme.of(context).segment : null,
          ),
          child: Center(
            heightFactor: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    tab.label,
                    textAlign: TextAlign.center,
                    style: MonniTypography.labelMd.copyWith(
                      color: selected
                          ? colors.text.primary
                          : colors.text.secondary,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                _Counter(count: tab.count, selected: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.count, required this.selected});

  final int count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = MonniColors.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 19, minHeight: 19),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? colors.brand.green : colors.bg.badge,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        MonniCountTabs.countText(count),
        style: MonniTypography.labelSm.copyWith(
          height: 1.2,
          color: selected ? colors.text.inverse : colors.text.secondary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
