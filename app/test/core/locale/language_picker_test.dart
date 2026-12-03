import 'package:commandvibe/core/locale/app_language.dart';
import 'package:commandvibe/core/locale/language_picker.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('LanguagePicker', () {
    late AppLanguage language;

    Future<void> pump(WidgetTester tester, Locale device) async {
      SharedPreferences.setMockInitialValues({});
      language = AppLanguage.load(await SharedPreferences.getInstance());
      await tester.pumpWidget(
        MaterialApp(
          locale: device,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: LanguagePicker(language: language)),
        ),
      );
    }

    testWidgets('should show the language in use before any choice', (
      tester,
    ) async {
      await pump(tester, const Locale('en'));

      expect(find.text('English'), findsOneWidget);
      expect(language.choice, LanguageChoice.device);
    });

    testWidgets('should offer the two languages and keep the chosen one', (
      tester,
    ) async {
      await pump(tester, const Locale('uk'));

      await tester.tap(find.byKey(const Key('app-language')));
      await tester.pumpAndSettle();
      expect(find.byType(DropdownMenuItem<LanguageChoice>), findsWidgets);
      expect(find.text('Як на пристрої'), findsNothing);
      await tester.tap(find.text('English').last);
      await tester.pumpAndSettle();

      expect(language.choice, LanguageChoice.english);
    });
  });
}
