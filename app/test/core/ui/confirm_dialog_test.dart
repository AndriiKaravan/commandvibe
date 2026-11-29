import 'package:commandvibe/core/ui/confirm_dialog.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('confirmDestructive', () {
    Future<List<bool>> pump(
      WidgetTester tester, {
      String? typeToConfirm,
    }) async {
      final answers = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => answers.add(
                await confirmDestructive(
                  context,
                  title: 'Видалити фото?',
                  body: 'Фото зникне з гри.',
                  confirmLabel: 'Видалити фото',
                  typeToConfirm: typeToConfirm,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return answers;
    }

    testWidgets('should do nothing when the person cancels', (tester) async {
      final answers = await pump(tester);

      await tester.tap(find.text('Скасувати'));
      await tester.pumpAndSettle();

      expect(answers, [false]);
    });

    testWidgets('should go ahead on the red verb button', (tester) async {
      final answers = await pump(tester);

      await tester.tap(find.byKey(const Key('confirm-destructive')));
      await tester.pumpAndSettle();

      expect(answers, [true]);
    });

    testWidgets('should confirm with Enter once the word is typed', (
      tester,
    ) async {
      final answers = await pump(tester, typeToConfirm: 'Office');

      await tester.enterText(find.byKey(const Key('confirm-typed')), 'Offic');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(answers, isEmpty);

      await tester.enterText(find.byKey(const Key('confirm-typed')), 'office');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(answers, [true]);
    });

    testWidgets('should keep the button off until the word is typed', (
      tester,
    ) async {
      final answers = await pump(tester, typeToConfirm: 'Office');

      await tester.tap(find.byKey(const Key('confirm-destructive')));
      await tester.pumpAndSettle();
      expect(answers, isEmpty);

      await tester.enterText(find.byKey(const Key('confirm-typed')), 'Office ');
      await tester.pump();
      await tester.tap(find.byKey(const Key('confirm-destructive')));
      await tester.pumpAndSettle();

      expect(answers, [true]);
    });

    testWidgets('should not take a different text', (tester) async {
      await pump(tester, typeToConfirm: 'Office');

      await tester.enterText(find.byKey(const Key('confirm-typed')), 'Offic');
      await tester.pump();

      final button = tester.widget<FilledButton>(
        find.byKey(const Key('confirm-destructive')),
      );
      expect(button.onPressed, isNull);
    });
  });
}
