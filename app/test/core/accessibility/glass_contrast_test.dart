import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/theme/glass_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contrast_test.dart' show contrast;

/// [top] painted over the opaque [bottom].
Color _over(Color top, Color bottom) => Color.alphaBlend(top, bottom);

void main() {
  group('Text on glass over the brightest background spot', () {
    for (final (name, theme) in [
      ('light', AppTheme.light()),
      ('dark', AppTheme.dark()),
    ]) {
      final glass = theme.extension<GlassTokens>()!;
      final scheme = theme.colorScheme;
      // A card is the fill over the page; the page is brightest at the heart of a blob, painted as in GlassBackground.
      final blobStrength = GlassBackground.blobStrength(theme.brightness);
      final worstCards = [
        for (final blob in glass.blobs)
          _over(
            glass.fill,
            _over(blob.withValues(alpha: blobStrength), glass.background),
          ),
        _over(glass.fill, glass.background),
      ];
      final solid = _over(glass.solidFill, glass.background);

      for (final (label, color) in [
        ('body text', scheme.onSurface),
        ('secondary text', glass.textSecondary),
        ('accent text', glass.accent),
        ('success text', glass.success),
        ('warning text', glass.warning),
      ]) {
        test(
          'should keep $label readable on a glass card in the $name theme (4.5:1)',
          () {
            for (final card in worstCards) {
              expect(
                contrast(color, card),
                greaterThanOrEqualTo(4.5),
                reason: '$label $color on card $card',
              );
            }
          },
        );

        test(
          'should keep $label readable on a solid card in the $name theme (4.5:1)',
          () {
            expect(contrast(color, solid), greaterThanOrEqualTo(4.5));
          },
        );
      }

      test(
        'should keep the selected row readable in the $name theme (4.5:1)',
        () {
          expect(
            contrast(glass.onAccent, glass.accentFill),
            greaterThanOrEqualTo(4.5),
          );
        },
      );
    }
  });
}
