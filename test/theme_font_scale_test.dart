import 'package:al_qamar_sighting/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('font scale is 1.02 (all fonts 2% larger)', () {
    expect(kFontScale, 1.02);
  });

  test('text theme sizes are the Material defaults x 1.02', () {
    final theme = buildAppTextTheme();
    // Tamanhos padrão do Material 3 x 1.02.
    expect(theme.displayLarge!.fontSize, closeTo(57 * 1.02, 0.01));
    expect(theme.displayMedium!.fontSize, closeTo(45 * 1.02, 0.01));
    expect(theme.displaySmall!.fontSize, closeTo(36 * 1.02, 0.01));
    expect(theme.headlineLarge!.fontSize, closeTo(32 * 1.02, 0.01));
    expect(theme.headlineMedium!.fontSize, closeTo(28 * 1.02, 0.01));
    expect(theme.headlineSmall!.fontSize, closeTo(24 * 1.02, 0.01));
    expect(theme.titleLarge!.fontSize, closeTo(22 * 1.02, 0.01));
    expect(theme.titleMedium!.fontSize, closeTo(16 * 1.02, 0.01));
    expect(theme.titleSmall!.fontSize, closeTo(14 * 1.02, 0.01));
    expect(theme.bodyLarge!.fontSize, closeTo(16 * 1.02, 0.01));
    expect(theme.bodyMedium!.fontSize, closeTo(14 * 1.02, 0.01));
    expect(theme.bodySmall!.fontSize, closeTo(12 * 1.02, 0.01));
    expect(theme.labelLarge!.fontSize, closeTo(14 * 1.02, 0.01));
    expect(theme.labelMedium!.fontSize, closeTo(12 * 1.02, 0.01));
    expect(theme.labelSmall!.fontSize, closeTo(11 * 1.02, 0.01));
  });

  test('text theme keeps the navy/gold colours and title weights', () {
    final theme = buildAppTextTheme();
    expect(theme.titleLarge!.color, const Color(0xFFD4AF37));
    expect(theme.titleLarge!.fontWeight, FontWeight.bold);
    expect(theme.titleMedium!.fontWeight, FontWeight.bold);
    expect(theme.bodyMedium!.color, const Color(0xFFF5E9C8));
  });
}
