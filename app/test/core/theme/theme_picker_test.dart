import 'package:commandvibe/core/theme/app_theme_mode.dart';
import 'package:commandvibe/core/theme/theme_picker.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

    testWidgets('should offer light, dark and system, system chosen first', (
      tester,
    ) async {
      await pump(tester, Builder(builder: (_) => ThemePicker(themeMode: mode)));

      expect(find.text('Світла'), findsOneWidget);
      expect(find.text('Темна'), findsOneWidget);
      expect(find.text('За системою'), findsOneWidget);
      expect(mode.value, ThemeMode.system);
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
