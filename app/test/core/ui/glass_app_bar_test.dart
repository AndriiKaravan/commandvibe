import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/core/ui/page_heading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('glassAppBar', () {
    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      testWidgets(
        'should blur without drawing a line under it in ${theme.brightness.name}',
        (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Builder(
                builder: (context) => Scaffold(
                  appBar: glassAppBar(context, title: const Text('Стрічка')),
                ),
              ),
            ),
          );

          final bar = tester.widget<AppBar>(find.byType(AppBar));
          expect(bar.shape, isNull);
          expect(find.byType(BackdropFilter), findsOneWidget);
        },
      );
    }
  });
}
