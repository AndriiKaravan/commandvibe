import 'dart:math' as math;

import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/core/theme/glass_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG contrast ratio of two opaque colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('Theme contrast', () {
    for (final (name, theme) in [
      ('light', AppTheme.light()),
      ('dark', AppTheme.dark()),
    ]) {
      test('should keep body text readable in the $name theme (4.5:1)', () {
        final scheme = theme.colorScheme;
        final glass = theme.extension<GlassTokens>()!;

        expect(
          contrast(scheme.onSurface, glass.background),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(scheme.onPrimary, scheme.primary),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(scheme.error, glass.background),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(scheme.onSurfaceVariant, glass.background),
          greaterThanOrEqualTo(4.5),
        );
      });
    }
  });
}
