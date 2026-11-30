import 'package:commandvibe/features/photos/ui/viewer_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ViewerKeys', () {
    Future<List<String>> pump(WidgetTester tester) async {
      final calls = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: ViewerKeys(
            onPrevious: () => calls.add('previous'),
            onNext: () => calls.add('next'),
            onClose: () => calls.add('close'),
            child: const Scaffold(body: Text('photo')),
          ),
        ),
      );
      return calls;
    }

    testWidgets('should move between photos with the arrow keys', (
      tester,
    ) async {
      final calls = await pump(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);

      expect(calls, ['next', 'previous']);
    });

    testWidgets('should close with Escape', (tester) async {
      final calls = await pump(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);

      expect(calls, ['close']);
    });

    testWidgets('should leave the keys to a text field that has the focus', (
      tester,
    ) async {
      final calls = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: ViewerKeys(
            onPrevious: () => calls.add('previous'),
            onNext: () => calls.add('next'),
            onClose: () => calls.add('close'),
            child: const Scaffold(body: TextField(key: Key('comment'))),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('comment')));
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);

      expect(calls, isEmpty);
    });

    testWidgets('should ignore other keys', (tester) async {
      final calls = await pump(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);

      expect(calls, isEmpty);
    });
  });
}
