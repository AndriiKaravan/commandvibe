import 'package:commandvibe/core/locale/app_language.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppLanguage', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test(
      'should follow the device until the person picks a language',
      () async {
        final language = AppLanguage.load(
          await SharedPreferences.getInstance(),
        );

        expect(language.choice, LanguageChoice.device);
        expect(language.value, isNull);
      },
    );

    test('should remember the choice across launches', () async {
      final prefs = await SharedPreferences.getInstance();
      await AppLanguage.load(prefs).choose(LanguageChoice.english);

      final again = AppLanguage.load(prefs);

      expect(again.choice, LanguageChoice.english);
      expect(again.value, const Locale('en'));
    });

    test('should go back to the device language', () async {
      final prefs = await SharedPreferences.getInstance();
      final language = AppLanguage.load(prefs);
      await language.choose(LanguageChoice.ukrainian);
      await language.choose(LanguageChoice.device);

      expect(language.value, isNull);
      expect(AppLanguage.load(prefs).choice, LanguageChoice.device);
    });
  });
}
