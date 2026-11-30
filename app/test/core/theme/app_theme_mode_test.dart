import 'package:commandvibe/core/theme/app_theme_mode.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppThemeMode', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('should follow the system until the person picks a theme', () async {
      final mode = AppThemeMode.load(await SharedPreferences.getInstance());

      expect(mode.value, ThemeMode.system);
    });

    test('should remember the choice across launches', () async {
      final prefs = await SharedPreferences.getInstance();
      await AppThemeMode.load(prefs).choose(ThemeMode.dark);

      expect(AppThemeMode.load(prefs).value, ThemeMode.dark);
    });

    test(
      'should fall back to the system on a value it does not know',
      () async {
        SharedPreferences.setMockInitialValues({'app_theme_mode': 'sepia'});
        final mode = AppThemeMode.load(await SharedPreferences.getInstance());

        expect(mode.value, ThemeMode.system);
      },
    );
  });
}
