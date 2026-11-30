import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/design/app_chip.dart';
import 'package:commandvibe/core/design/list_row.dart';
import 'package:commandvibe/core/design/tab_strip.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/features/profile/profile_link_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Everything a finger presses is at least 48 logical pixels high, on a phone and on a desktop.
void main() {
  group('Touch targets', () {
    for (final platform in [TargetPlatform.android, TargetPlatform.macOS]) {
      testWidgets('should be at least 48 px on $platform', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(blur: false).copyWith(platform: platform),
            home: Scaffold(
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppChip(
                    key: const Key('chip'),
                    label: 'Усі',
                    selected: false,
                    onSelected: (_) {},
                  ),
                  AppButton.secondary(
                    key: const Key('button'),
                    label: 'Так',
                    onPressed: () {},
                  ),
                  AppListRow(
                    key: const Key('row'),
                    title: 'Група',
                    onTap: () {},
                  ),
                  ProfileLinkRow(
                    key: const Key('link'),
                    icon: Icons.help_outline,
                    label: 'Як грати',
                    onTap: () {},
                  ),
                  AppTabStrip(
                    key: const Key('tabs'),
                    labels: const ['Огляд'],
                    index: 0,
                    onChanged: (_) {},
                  ),
                ],
              ),
            ),
          ),
        );

        for (final key in ['chip', 'button', 'row', 'link', 'tabs']) {
          expect(
            tester.getSize(find.byKey(Key(key))).height,
            greaterThanOrEqualTo(48),
            reason: key,
          );
        }
      });
    }
  });
}
