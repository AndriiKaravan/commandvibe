import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppTheme filled buttons', () {
    testWidgets('should be as wide as their label beside other widgets', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(blur: false),
          home: Scaffold(
            body: Row(
              children: [
                FilledButton(
                  key: const Key('one'),
                  onPressed: () {},
                  child: const Text('Go'),
                ),
                const Text('next to it'),
              ],
            ),
          ),
        ),
      );

      expect(tester.getSize(find.byKey(const Key('one'))).width, lessThan(200));
      expect(find.text('next to it'), findsOneWidget);
    });

    testWidgets('should still fill a column that stretches its children', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(blur: false),
          home: Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  key: const Key('one'),
                  onPressed: () {},
                  child: const Text('Go'),
                ),
              ],
            ),
          ),
        ),
      );

      expect(tester.getSize(find.byKey(const Key('one'))).width, 400);
    });
  });
}
