import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('GlassPage with the keyboard up', () {
    testWidgets(
      'should keep its footer above the keyboard and scroll the rest',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1;
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            home: GlassPage(
              title: 'Нова група',
              footer: FilledButton(
                key: const Key('create'),
                onPressed: () {},
                child: const Text('Створити'),
              ),
              children: [
                for (var i = 0; i < 12; i++)
                  SizedBox(height: 48, child: Text('$i')),
              ],
            ),
          ),
        );

        final button = tester.getRect(find.byKey(const Key('create')));
        expect(button.bottom, lessThanOrEqualTo(500));
        expect(button.bottom, greaterThan(420));
        await tester.scrollUntilVisible(find.text('11'), 100);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
