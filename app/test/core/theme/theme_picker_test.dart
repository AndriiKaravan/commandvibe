import 'package:commandvibe/core/theme/app_theme_mode.dart';
import 'package:commandvibe/core/theme/theme_picker.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/key_screens.dart';
import '../../support/test_fonts.dart';

void main() {
  group('ThemePicker', () {
    late AppThemeMode mode;

    Future<void> pump(WidgetTester tester, Widget child) async {
      SharedPreferences.setMockInitialValues({});
      mode = AppThemeMode.load(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: Center(child: child)),
        ),
      );
    }

    testWidgets(
      'should offer auto, light and dark across the width, auto first',
      (tester) async {
        await pump(
          tester,
          Builder(builder: (_) => ThemePicker(themeMode: mode)),
        );

        expect(find.text('Світла'), findsOneWidget);
        expect(find.text('Темна'), findsOneWidget);
        expect(find.text('Авто'), findsOneWidget);
        expect(mode.value, ThemeMode.system);
        expect(
          tester.getSize(find.byKey(const Key('app-theme'))).width,
          tester.getSize(find.byType(ThemePicker)).width,
        );
      },
    );

    testWidgets('should show every name whole on a narrow phone', (
      tester,
    ) async {
      // The app's own theme and real glyphs: the test font is far wider than what people see.
      if (!await loadTestFonts()) {
        markTestSkipped('SDK fonts not found');
        return;
      }
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      mode = AppThemeMode.load(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        keyScreenApp(
          Padding(
            padding: const EdgeInsets.all(32),
            child: ThemePicker(themeMode: mode),
          ),
          Brightness.light,
        ),
      );

      for (final name in ['Авто', 'Світла', 'Темна']) {
        final words = tester.renderObject<RenderParagraph>(find.text(name));
        expect(
          words.size.width,
          greaterThanOrEqualTo(
            words.getMaxIntrinsicWidth(double.infinity) - 0.5,
          ),
          reason: '$name is cut off',
        );
      }
    });

    testWidgets('should switch the theme and keep it on the device', (
      tester,
    ) async {
      await pump(tester, Builder(builder: (_) => ThemePicker(themeMode: mode)));

      await tester.tap(find.text('Темна'));
      await tester.pump();

      expect(mode.value, ThemeMode.dark);
      final prefs = await SharedPreferences.getInstance();
      expect(AppThemeMode.load(prefs).value, ThemeMode.dark);
    });

    testWidgets('should switch from the rail menu too', (tester) async {
      await pump(
        tester,
        Builder(builder: (_) => ThemeMenuButton(themeMode: mode)),
      );

      await tester.tap(find.byKey(const Key('theme-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Світла'));
      await tester.pumpAndSettle();

      expect(mode.value, ThemeMode.light);
    });
  });
}
