import 'dart:ui';

import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/wcag.dart';

/// Minimum contrast for normal text (WCAG AA).
const double minTextContrast = 4.5;

void main() {
  group('contrastRatio', () {
    test('black on white is 21:1', () {
      expect(
        contrastRatio(const Color(0xFF000000), const Color(0xFFFFFFFF)),
        closeTo(21, 0.001),
      );
    });

    test('a color on itself is 1:1', () {
      expect(
        contrastRatio(const Color(0xFF2E6B4D), const Color(0xFF2E6B4D)),
        closeTo(1, 0.001),
      );
    });

    test('order of the colors does not matter', () {
      const a = Color(0xFF22251F);
      const b = Color(0xFFF8F7F2);
      expect(contrastRatio(a, b), contrastRatio(b, a));
    });
  });

  group('text pairs reach $minTextContrast:1', () {
    const colors = MonniColors.light;

    // Table "Contrastes que deben probarse" in docs/design-tokens.md.
    final pairs = <String, (Color text, Color background)>{
      'text/primary on bg/app': (colors.text.primary, colors.bg.app),
      'text/secondary on bg/app': (colors.text.secondary, colors.bg.app),
      'text/tertiary on bg/app': (colors.text.tertiary, colors.bg.app),
      'brand/green on bg/app': (colors.brand.green, colors.bg.app),
      'status/danger-text on bg/app': (colors.status.dangerText, colors.bg.app),
      'status/danger-text on brand/coral-soft': (
        colors.status.dangerText,
        colors.brand.coralSoft,
      ),
      'text/inverse on status/expense': (
        colors.text.inverse,
        colors.status.expense,
      ),
      'text/inverse on status/income': (
        colors.text.inverse,
        colors.status.income,
      ),
      'brand/green on tone/green-bg': (
        colors.brand.green,
        colors.tone.green.bg,
      ),
      'brand/green on brand/green-soft': (
        colors.brand.green,
        colors.brand.greenSoft,
      ),
      // Overlays are translucent: blend them over what they sit on.
      'overlay/on-brand-text-muted on brand/green-card': (
        Color.alphaBlend(
          colors.overlay.onBrandTextMuted,
          colors.brand.greenCard,
        ),
        colors.brand.greenCard,
      ),
      'text/inverse on overlay/on-brand-fill (delta pill)': (
        colors.text.inverse,
        Color.alphaBlend(colors.overlay.onBrandFill, colors.brand.greenCard),
      ),
      'text/inverse on brand/green-card': (
        colors.text.inverse,
        colors.brand.greenCard,
      ),
      'text/secondary on brand/green-soft': (
        colors.text.secondary,
        colors.brand.greenSoft,
      ),
      'text/secondary on brand/coral-soft': (
        colors.text.secondary,
        colors.brand.coralSoft,
      ),
      'brand/green on bg/surface': (colors.brand.green, colors.bg.surface),
      // Negative available amount on the summary card.
      'brand/coral-soft on brand/green-card': (
        colors.brand.coralSoft,
        colors.brand.greenCard,
      ),
      // Presupuesto (Sprint 4).
      'text/primary on tone/yellow-bg (alert near)': (
        colors.text.primary,
        colors.tone.yellow.bg,
      ),
      'text/primary on brand/coral-soft (alert exceeded)': (
        colors.text.primary,
        colors.brand.coralSoft,
      ),
      'text/primary on brand/green-soft (notice title)': (
        colors.text.primary,
        colors.brand.greenSoft,
      ),
      'text/icon on brand/green-soft (notice description)': (
        colors.text.icon,
        colors.brand.greenSoft,
      ),
      'text/primary on bg/field-icon (limit field)': (
        colors.text.primary,
        colors.bg.fieldIcon,
      ),
      // Figma's text/tertiary is 4.26:1 here, so the placeholder uses
      // text/secondary.
      'text/secondary on bg/field-icon (limit placeholder)': (
        colors.text.secondary,
        colors.bg.fieldIcon,
      ),
      'status/danger-text on bg/surface (limit error)': (
        colors.status.dangerText,
        colors.bg.surface,
      ),
      'text/secondary on bg/surface (budget row)': (
        colors.text.secondary,
        colors.bg.surface,
      ),
      'text/tertiary on bg/surface (budget row limit)': (
        colors.text.tertiary,
        colors.bg.surface,
      ),
      'status/danger-text on bg/surface (budget row exceeded)': (
        colors.status.dangerText,
        colors.bg.surface,
      ),
      'text/inverse on brand/green-card (donut, totals)': (
        colors.text.inverse,
        colors.brand.greenCard,
      ),
    };

    for (final MapEntry(key: name, value: (text, background))
        in pairs.entries) {
      test(name, () {
        final ratio = contrastRatio(text, background);
        expect(
          ratio,
          greaterThanOrEqualTo(minTextContrast),
          reason: '$name is ${ratio.toStringAsFixed(2)}:1',
        );
      });
    }
  });
}
