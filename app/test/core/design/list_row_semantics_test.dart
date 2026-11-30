import 'package:commandvibe/core/design/list_row.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppListRow', () {
    testWidgets(
      'should be a button for a screen reader when it can be tapped',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(blur: false),
            home: Scaffold(
              body: AppListRow(title: 'Група', onTap: () {}),
            ),
          ),
        );

        final node = tester.getSemantics(find.text('Група'));
        expect(node.flagsCollection.isButton, isTrue);
        handle.dispose();
      },
    );

    testWidgets('should not claim to be a button when it does nothing', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(blur: false),
          home: const Scaffold(body: AppListRow(title: 'Група')),
        ),
      );

      final node = tester.getSemantics(find.text('Група'));
      expect(node.flagsCollection.isButton, isFalse);
      handle.dispose();
    });
  });
}
