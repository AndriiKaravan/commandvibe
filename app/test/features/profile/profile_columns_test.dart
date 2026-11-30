import 'package:commandvibe/features/profile/profile_columns.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ProfileColumns', () {
    Future<void> pump(WidgetTester tester, double width) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProfileColumns(
                left: [Text('left', key: Key('left'))],
                right: [Text('right', key: Key('right'))],
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('should put the two groups side by side on a wide page', (
      tester,
    ) async {
      await pump(tester, 1440);

      final left = tester.getTopLeft(find.byKey(const Key('left')));
      final right = tester.getTopLeft(find.byKey(const Key('right')));
      expect(right.dx, greaterThan(left.dx));
      expect(right.dy, left.dy);
    });

    testWidgets('should stack them on a phone, left group first', (
      tester,
    ) async {
      await pump(tester, 375);

      final left = tester.getTopLeft(find.byKey(const Key('left')));
      final right = tester.getTopLeft(find.byKey(const Key('right')));
      expect(right.dx, left.dx);
      expect(right.dy, greaterThan(left.dy));
    });
  });
}
