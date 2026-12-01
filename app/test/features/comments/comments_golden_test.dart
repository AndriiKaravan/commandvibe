import 'dart:io';

import 'package:commandvibe/features/comments/data/comments_models.dart';
import 'package:commandvibe/features/comments/ui/comments_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/key_screens.dart';
import '../../support/test_fonts.dart';

CommentItem _item(
  String id,
  String name,
  String text, {
  bool canEdit = false,
  bool canDelete = false,
  DateTime? editedAt,
}) => CommentItem(
  id: id,
  memberId: 'm-$id',
  displayName: name,
  text: text,
  createdAt: DateTime(2026, 12, 2, 8),
  editedAt: editedAt,
  mine: canEdit,
  canEdit: canEdit,
  canDelete: canDelete,
);

/// The comment list with the ⋮ menu button and the "edited" mark, made on macOS like the other goldens.
void main() {
  group('CommentsList golden', skip: !Platform.isMacOS, () {
    var fontsLoaded = false;

    setUpAll(() async {
      fontsLoaded = await loadTestFonts();
    });

    for (final brightness in Brightness.values) {
      testWidgets('should look the same in ${brightness.name}', (tester) async {
        if (!fontsLoaded) {
          markTestSkipped('SDK fonts not found');
          return;
        }
        tester.view.physicalSize = const Size(375, 420);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          keyScreenApp(
            Padding(
              padding: const EdgeInsets.all(16),
              child: CommentsList(
                items: [
                  _item('1', 'Анна', 'Гарно вийшло!'),
                  _item(
                    '2',
                    'Борис',
                    'Моє, виправлене',
                    canEdit: true,
                    canDelete: true,
                    editedAt: DateTime(2026, 12, 2, 9),
                  ),
                  _item(
                    '3',
                    'Олена',
                    'Організатор може лише видалити',
                    canDelete: true,
                  ),
                ],
                onDelete: (_) {},
                onEdit: (_, _) async => null,
                now: DateTime(2026, 12, 3, 15, 30),
              ),
            ),
            brightness,
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/comments_${brightness.name}.png'),
        );
      });
    }
  });
}
