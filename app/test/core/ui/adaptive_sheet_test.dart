import 'package:commandvibe/core/ui/adaptive_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('showAdaptiveSheet', () {
    Future<List<String?>> open(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final results = <String?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(
                await showAdaptiveSheet<String>(
                  context,
                  builder: (context) => TextButton(
                    onPressed: () => Navigator.pop(context, 'done'),
                    child: const Text('inside'),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return results;
    }

    testWidgets('should slide up from the bottom on a phone', (tester) async {
      await open(tester, const Size(390, 844));

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
    });

    testWidgets('should be a centred dialog on a wide screen', (tester) async {
      final results = await open(tester, const Size(1440, 900));

      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      await tester.tap(find.text('inside'));
      await tester.pumpAndSettle();
      expect(results, ['done']);
    });
  });
}
