import 'package:commandvibe/core/design/tab_strip.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/core/theme/glass_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contrast_test.dart' show contrast;

/// The three levels of text stay apart without leaning on colour alone: the secondary one is clearly dimmer than the
/// body, and the accent one stands out by weight where its lightness is near the secondary's.
void main() {
  group('Text hierarchy', () {
    for (final (name, theme) in [
      ('light', AppTheme.light()),
      ('dark', AppTheme.dark()),
    ]) {
      test(
        'should keep secondary text clearly dimmer than the body in the $name theme',
        () {
          final glass = theme.extension<GlassTokens>()!;
          // Lightness is cramped near black, so the gap is measured as contrast against the page.
          final page = glass.background;
          final body = contrast(theme.colorScheme.onSurface, page);
          final secondary = contrast(glass.textSecondary, page);

          expect(body - secondary, greaterThanOrEqualTo(1.5));
        },
      );
    }

    testWidgets(
      'should set the chosen tab apart by weight, not only by colour',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(blur: false),
            home: Scaffold(
              body: AppTabStrip(
                labels: const ['Перша', 'Друга'],
                index: 0,
                onChanged: (_) {},
              ),
            ),
          ),
        );

        final chosen = tester.widget<Text>(find.text('Перша')).style!;
        final other = tester.widget<Text>(find.text('Друга')).style!;
        expect(chosen.fontWeight!.value, greaterThan(other.fontWeight!.value));
      },
    );
  });
}
