import 'package:commandvibe/features/comments/ui/comments_section.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, {required bool sends}) =>
    tester.pumpWidget(
      MaterialApp(
        locale: const Locale('uk'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Column(
            children: [
              const Expanded(child: Center(child: Text('photo'))),
              CommentInput(
                sending: false,
                error: null,
                onSend: (_) async => sends,
              ),
            ],
          ),
        ),
      ),
    );

Future<void> _type(WidgetTester tester) async {
  await tester.tap(find.byType(TextField));
  await tester.enterText(find.byType(TextField), 'Гарно');
  await tester.pump();
  expect(tester.testTextInput.isVisible, isTrue);
}

void main() {
  group('CommentInput keyboard', () {
    testWidgets('should close once the comment is sent', (tester) async {
      await _pump(tester, sends: true);
      await _type(tester);

      await tester.tap(find.byKey(const Key('send-comment')));
      await tester.pumpAndSettle();

      expect(tester.testTextInput.isVisible, isFalse);
    });

    testWidgets('should stay for another try when sending fails', (
      tester,
    ) async {
      await _pump(tester, sends: false);
      await _type(tester);

      await tester.tap(find.byKey(const Key('send-comment')));
      await tester.pumpAndSettle();

      expect(tester.testTextInput.isVisible, isTrue);
    });

    testWidgets('should close on a tap outside the field', (tester) async {
      await _pump(tester, sends: true);
      await _type(tester);

      await tester.tap(find.text('photo'));
      await tester.pumpAndSettle();

      expect(tester.testTextInput.isVisible, isFalse);
    });
  });
}
