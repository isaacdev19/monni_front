import 'dart:math' as math;

import 'package:design_system/src/molecules/monni_bill_card.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// The [MonniBillCard]s of Inicio side by side (Figma «Pagos», 52:1437):
/// [slots] equal columns 11 px apart, every card as tall as the tallest.
/// Fewer cards keep the width of a slot.
///
/// When a slot is too narrow for a card ([minSlotWidth]) or the text is
/// large (from [largeTextScale]), the cards go one per line, full width,
/// 10 px apart, so names and amounts are never cut.
class MonniBillRow extends StatelessWidget {
  /// Creates the row of [cards], at most [slots] of them.
  const MonniBillRow({
    required this.cards,
    this.slots = 3,
    this.minSlotWidth = 96,
    this.largeTextScale = 1.3,
    super.key,
  });

  /// The cards, in order. Only the first [slots] are shown.
  final List<MonniBillCard> cards;

  /// How many columns the row has.
  final int slots;

  /// Narrowest column before the cards go one per line.
  final double minSlotWidth;

  /// Text scale from which the cards go one per line.
  final double largeTextScale;

  static const double _gap = 11;
  static const double _lineGap = 10;

  @override
  Widget build(BuildContext context) {
    final largeText =
        MediaQuery.textScalerOf(context).scale(10) / 10 >= largeTextScale;
    return LayoutBuilder(
      builder: (context, constraints) {
        final shown = cards.take(slots).toList();
        final slot = (constraints.maxWidth - _gap * (slots - 1)) / slots;
        if (largeText || slot < minSlotWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, card) in shown.indexed) ...[
                if (index > 0) const SizedBox(height: _lineGap),
                card,
              ],
            ],
          );
        }
        return _EqualRow(slots: slots, gap: _gap, children: shown);
      },
    );
  }
}

/// Lays [children] out in [slots] equal columns, all as tall as the
/// tallest. Unlike `IntrinsicHeight`, it measures each child by laying it
/// out, so children may hold a `LayoutBuilder`.
class _EqualRow extends MultiChildRenderObjectWidget {
  const _EqualRow({
    required this.slots,
    required this.gap,
    required super.children,
  });

  final int slots;
  final double gap;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderEqualRow(slots: slots, gap: gap);

  @override
  void updateRenderObject(BuildContext context, _RenderEqualRow renderObject) {
    renderObject
      ..slots = slots
      ..gap = gap;
  }
}

class _EqualRowParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderEqualRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _EqualRowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _EqualRowParentData> {
  _RenderEqualRow({required this._slots, required this._gap});

  int _slots;
  set slots(int value) {
    if (value == _slots) return;
    _slots = value;
    markNeedsLayout();
  }

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _EqualRowParentData) {
      child.parentData = _EqualRowParentData();
    }
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final slot = math.max(0, (width - _gap * (_slots - 1)) / _slots).toDouble();
    // First pass: each child at its own height.
    var height = 0.0;
    var child = firstChild;
    while (child != null) {
      child.layout(BoxConstraints.tightFor(width: slot), parentUsesSize: true);
      height = math.max(height, child.size.height);
      child = childAfter(child);
    }
    // Second pass: all at the tallest height.
    var x = 0.0;
    child = firstChild;
    while (child != null) {
      child.layout(BoxConstraints.tightFor(width: slot, height: height));
      (child.parentData! as _EqualRowParentData).offset = Offset(x, 0);
      x += slot + _gap;
      child = childAfter(child);
    }
    size = constraints.constrain(Size(width, height));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
