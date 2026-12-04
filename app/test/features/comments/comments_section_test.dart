import 'package:commandvibe/features/comments/data/comments_models.dart';
import 'package:commandvibe/features/comments/ui/comments_section.dart';
import 'package:commandvibe/features/comments/ui/comments_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

CommentItem _comment(
  String id,
  String text, {
  bool canDelete = false,
  bool canEdit = false,
  DateTime? editedAt,
  DateTime? createdAt,
  String name = 'Олена',
}) => CommentItem(
  id: id,
  memberId: 'm-$id',
  displayName: name,
  text: text,
  createdAt: createdAt ?? DateTime.utc(2026, 12, 2, 8),
  editedAt: editedAt,
  mine: canEdit,
  canEdit: canEdit,
  canDelete: canDelete,
);

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('uk'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  group('CommentsList', () {
    testWidgets('should say there are no comments yet', (tester) async {
      await tester.pumpWidget(
        _app(
          CommentsList(
            items: const [],
            onDelete: (_) {},
            onEdit: (_, _) async => null,
          ),
        ),
      );

      expect(find.text('Поки без коментарів'), findsOneWidget);
    });

    testWidgets('should list who wrote what', (tester) async {
      await tester.pumpWidget(
        _app(
          CommentsList(
            items: [
              _comment('1', 'Гарно!', name: 'Анна'),
              _comment('2', 'Круто', name: 'Борис'),
            ],
            onDelete: (_) {},
            onEdit: (_, _) async => null,
          ),
        ),
      );

      expect(find.textContaining('Анна', findRichText: true), findsOneWidget);
      expect(find.text('Гарно!'), findsOneWidget);
      expect(find.textContaining('Борис', findRichText: true), findsOneWidget);
    });

    testWidgets('should offer delete only where the server allows it', (
      tester,
    ) async {
      final deleted = <String>[];
      await tester.pumpWidget(
        _app(
          CommentsList(
            items: [
              _comment('1', 'чуже'),
              _comment('2', 'моє', canDelete: true),
            ],
            onDelete: deleted.add,
            onEdit: (_, _) async => null,
          ),
        ),
      );

      expect(find.byKey(const Key('comment-menu-1')), findsNothing);
      await tester.tap(find.byKey(const Key('comment-menu-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('delete-comment-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-destructive')));
      await tester.pumpAndSettle();

      expect(deleted, ['2']);
    });

    testWidgets('should offer only the actions the server allows', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          CommentsList(
            items: [
              _comment('1', 'чуже, але організатор видаляє', canDelete: true),
              _comment('2', 'моє', canDelete: true, canEdit: true),
            ],
            onDelete: (_) {},
            onEdit: (_, _) async => null,
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('comment-menu-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('edit-comment-1')), findsNothing);
      expect(find.byKey(const Key('delete-comment-1')), findsOneWidget);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('comment-menu-2')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('edit-comment-2')), findsOneWidget);
      expect(find.byKey(const Key('delete-comment-2')), findsOneWidget);
    });

    testWidgets('should show no menu when there is nothing to do', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          CommentsList(
            items: [_comment('1', 'чуже')],
            onDelete: (_) {},
            onEdit: (_, _) async => null,
          ),
        ),
      );

      expect(find.byKey(const Key('comment-menu-1')), findsNothing);
      expect(find.byIcon(Icons.more_vert), findsNothing);
    });

    testWidgets('should report someone else\'s comment with a reason', (
      tester,
    ) async {
      final reports = <String>[];
      await tester.pumpWidget(
        _app(
          CommentsList(
            items: [_comment('1', 'чуже')],
            onDelete: (_) {},
            onEdit: (_, _) async => null,
            onReport: (item, reason) async =>
                reports.add('${item.id}:${reason.name}'),
            onBlock: (_) async {},
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('comment-menu-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('report-comment-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Образливий або недоречний'));
      await tester.pumpAndSettle();

      expect(reports, ['1:inappropriate']);
    });

    testWidgets('should block the writer only after the person confirms', (
      tester,
    ) async {
      final blocked = <String>[];
      await tester.pumpWidget(
        _app(
          CommentsList(
            items: [_comment('1', 'чуже')],
            onDelete: (_) {},
            onEdit: (_, _) async => null,
            onReport: (_, _) async {},
            onBlock: (item) async => blocked.add(item.memberId),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('comment-menu-1')));
      await tester.pumpAndSettle();
      expect(find.text('Заблокувати автора'), findsOneWidget);
      await tester.tap(find.byKey(const Key('block-writer-1')));
      await tester.pumpAndSettle();
      expect(blocked, isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, 'Заблокувати'));
      await tester.pumpAndSettle();

      expect(blocked, ['m-1']);
    });

    testWidgets('should not offer report or block on my own comment', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          CommentsList(
            items: [_comment('1', 'моє', canEdit: true, canDelete: true)],
            onDelete: (_) {},
            onEdit: (_, _) async => null,
            onReport: (_, _) async {},
            onBlock: (_) async {},
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('comment-menu-1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('report-comment-1')), findsNothing);
      expect(find.byKey(const Key('block-writer-1')), findsNothing);
    });

    testWidgets('should edit with the current text and mark it edited', (
      tester,
    ) async {
      final edits = <(String, String)>[];
      await tester.pumpWidget(
        _app(
          CommentsList(
            items: [_comment('2', 'старий текст', canEdit: true)],
            onDelete: (_) {},
            onEdit: (id, text) async {
              edits.add((id, text));
              return null;
            },
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('comment-menu-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('edit-comment-2')));
      await tester.pumpAndSettle();
      final field = tester.widget<TextField>(
        find.byKey(const Key('comment-edit-field')),
      );
      expect(field.controller!.text, 'старий текст');
      await tester.enterText(
        find.byKey(const Key('comment-edit-field')),
        'новий текст',
      );
      await tester.tap(find.byKey(const Key('comment-edit-save')));
      await tester.pumpAndSettle();

      expect(edits, [('2', 'новий текст')]);
      expect(find.byKey(const Key('comment-edit-field')), findsNothing);
    });

    testWidgets('should keep the dialog and say why when the edit is refused', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          CommentsList(
            items: [_comment('2', 'текст', canEdit: true)],
            onDelete: (_) {},
            onEdit: (_, _) async => CommentError.tooLong,
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('comment-menu-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('edit-comment-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('comment-edit-save')));
      await tester.pumpAndSettle();

      expect(find.text('Не більше 500 символів'), findsOneWidget);
      expect(find.byKey(const Key('comment-edit-field')), findsOneWidget);
    });

    testWidgets('should change nothing when the edit is cancelled', (
      tester,
    ) async {
      final edits = <String>[];
      await tester.pumpWidget(
        _app(
          CommentsList(
            items: [_comment('2', 'текст', canEdit: true)],
            onDelete: (_) {},
            onEdit: (id, _) async {
              edits.add(id);
              return null;
            },
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('comment-menu-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('edit-comment-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Скасувати'));
      await tester.pumpAndSettle();

      expect(edits, isEmpty);
      expect(find.byKey(const Key('comment-edit-field')), findsNothing);
    });

    testWidgets('should show when each comment was written', (tester) async {
      await tester.pumpWidget(
        _app(
          CommentsList(
            items: [
              _comment(
                '1',
                'щойно написав',
                createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
              ),
              _comment('2', 'давно', createdAt: DateTime(2020, 3, 4, 10)),
            ],
            onDelete: (_) {},
            onEdit: (_, _) async => null,
          ),
        ),
      );

      expect(find.textContaining('5 хв', findRichText: true), findsOneWidget);
      expect(
        find.textContaining('4 бер. 2020', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('should mark only the edited comments', (tester) async {
      await tester.pumpWidget(
        _app(
          CommentsList(
            items: [
              _comment('1', 'не змінений'),
              _comment('2', 'змінений', editedAt: DateTime.utc(2026, 12, 2, 9)),
            ],
            onDelete: (_) {},
            onEdit: (_, _) async => null,
          ),
        ),
      );

      expect(
        find.textContaining('змінено', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('should keep the comment when the person cancels', (
      tester,
    ) async {
      final deleted = <String>[];
      await tester.pumpWidget(
        _app(
          CommentsList(
            items: [_comment('2', 'моє', canDelete: true)],
            onDelete: deleted.add,
            onEdit: (_, _) async => null,
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('comment-menu-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('delete-comment-2')));
      await tester.pumpAndSettle();
      expect(find.text('Видалити коментар?'), findsOneWidget);
      await tester.tap(find.text('Скасувати'));
      await tester.pumpAndSettle();

      expect(deleted, isEmpty);
    });
  });

  group('CommentInput', () {
    testWidgets('should send what was typed and clear the field', (
      tester,
    ) async {
      final sent = <String>[];
      await tester.pumpWidget(
        _app(
          CommentInput(
            sending: false,
            error: null,
            onSend: (text) async {
              sent.add(text);
              return true;
            },
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Привіт усім');
      await tester.tap(find.byKey(const Key('send-comment')));
      await tester.pump();

      expect(sent, ['Привіт усім']);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '',
      );
    });

    testWidgets(
      'should keep the typed text when the comment was not accepted',
      (tester) async {
        await tester.pumpWidget(
          _app(
            CommentInput(
              sending: false,
              error: null,
              onSend: (text) async => false,
            ),
          ),
        );

        await tester.enterText(
          find.byType(TextField),
          'довгий текст, який шкода втратити',
        );
        await tester.tap(find.byKey(const Key('send-comment')));
        await tester.pump();

        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'довгий текст, який шкода втратити',
        );
      },
    );

    testWidgets('should not send while a send is on its way', (tester) async {
      final sent = <String>[];
      await tester.pumpWidget(
        _app(
          CommentInput(
            sending: true,
            error: null,
            onSend: (text) async {
              sent.add(text);
              return true;
            },
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'ще');
      await tester.tap(
        find.byKey(const Key('send-comment')),
        warnIfMissed: false,
      );
      await tester.pump();

      expect(sent, isEmpty);
    });

    testWidgets('should show the reason when a comment is refused', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          CommentInput(
            sending: false,
            error: CommentError.tooLong,
            onSend: (_) async => false,
          ),
        ),
      );

      expect(find.text('Не більше 500 символів'), findsOneWidget);
    });
  });
}
