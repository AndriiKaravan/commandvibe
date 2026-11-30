import 'package:commandvibe/core/design/step_strip.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StepStrip', () {
    testWidgets('should let a step be wrapped, for a tutorial to point at it', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(blur: false),
          home: Scaffold(
            body: StepStrip(
              steps: [
                StepItem(
                  title: 'One',
                  caption: 'a',
                  icon: Icons.add,
                  state: StepProgress.current,
                  wrap: (card) =>
                      KeyedSubtree(key: const Key('target'), child: card),
                ),
                const StepItem(
                  title: 'Two',
                  caption: 'b',
                  icon: Icons.add,
                  state: StepProgress.todo,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('target')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('target')),
          matching: find.text('One'),
        ),
        findsOneWidget,
      );
    });
  });
}
