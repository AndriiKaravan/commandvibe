import 'package:commandvibe/features/comments/data/comments_repository.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/features/photos/ui/complaints_view.dart';
import 'package:commandvibe/features/photos/ui/complaints_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ks_core/testing.dart';

import 'fake_photos_repository.dart';

class _Comments extends Fake implements CommentsRepository {
  final deleted = <String>[];

  @override
  Future<void> delete(
    String groupId,
    int dayIndex,
    String authorMemberId,
    String commentId,
  ) async => deleted.add('$dayIndex/$authorMemberId/$commentId');
}

class _Groups extends Fake implements GroupsRepository {
  final removed = <String>[];

  @override
  Future<void> remove(String groupId, String memberId) async =>
      removed.add(memberId);
}

final _comment = CommentReportItem(
  commentId: 'k1',
  dayIndex: 1,
  photoAuthorId: 'p1',
  memberId: 'w1',
  displayName: 'Olena',
  text: 'rude',
  reasons: const {ComplaintReason.inappropriate: 1},
  reporters: const [ComplainerItem(memberId: 'm2', displayName: 'Taras')],
  firstAt: DateTime.utc(2026, 12, 4, 9),
);

final _member = MemberReportItem(
  memberId: 'b1',
  displayName: 'Petro',
  reporters: const [ComplainerItem(memberId: 'm2', displayName: 'Taras')],
  firstAt: DateTime.utc(2026, 12, 4, 10),
);

void main() {
  group('ComplaintsViewModel', () {
    late FakePhotosRepository photos;
    late _Comments comments;
    late _Groups groups;
    late ComplaintsViewModel viewModel;

    setUp(() {
      photos = FakePhotosRepository()
        ..queue = ComplaintsQueue(comments: [_comment], members: [_member]);
      comments = _Comments();
      groups = _Groups();
      viewModel = ComplaintsViewModel(
        photos,
        FakeRealtimeClient(),
        groupId: 'g1',
        comments: comments,
        groups: groups,
      );
    });

    tearDown(() => viewModel.dispose());

    test(
      'should count photos, comments and blocked members together',
      () async {
        await viewModel.load();

        expect(viewModel.count, 2);
        expect(viewModel.queue.comments.single.text, 'rude');
      },
    );

    test('should delete a reported comment and reload', () async {
      await viewModel.load();
      photos.queue = const ComplaintsQueue();

      await viewModel.deleteComment(_comment);

      expect(comments.deleted, ['1/p1/k1']);
      expect(viewModel.count, 0);
    });

    test('should dismiss reports about a comment and a member', () async {
      await viewModel.dismissComment(_comment);
      await viewModel.dismissMember(_member);

      expect(photos.actions, ['dismiss-comment:k1', 'dismiss-member:b1']);
    });

    test('should remove a blocked member from the game', () async {
      await viewModel.removeMember(_member);

      expect(groups.removed, ['b1']);
    });
  });

  group('ComplaintsBody', () {
    late FakePhotosRepository photos;
    late _Comments comments;
    late _Groups groups;
    late ComplaintsViewModel viewModel;

    setUp(() {
      photos = FakePhotosRepository()
        ..queue = ComplaintsQueue(comments: [_comment], members: [_member]);
      comments = _Comments();
      groups = _Groups();
      viewModel = ComplaintsViewModel(
        photos,
        FakeRealtimeClient(),
        groupId: 'g1',
        comments: comments,
        groups: groups,
      );
    });

    tearDown(() => viewModel.dispose());

    Future<void> show(WidgetTester tester) async {
      await viewModel.load();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ComplaintsBody(viewModel: viewModel, groupId: 'g1'),
          ),
        ),
      );
    }

    testWidgets('should show the reported comment text and who blocked whom', (
      tester,
    ) async {
      await show(tester);

      expect(find.text('Коментарі'), findsOneWidget);
      expect(find.text('rude'), findsOneWidget);
      expect(find.text('Поскаржились: Taras'), findsOneWidget);
      expect(find.text('Заблоковані учасники'), findsOneWidget);
      expect(find.text('Petro'), findsOneWidget);
      expect(find.text('Заблокували: Taras'), findsOneWidget);
    });

    testWidgets('should delete a reported comment once confirmed', (
      tester,
    ) async {
      await show(tester);

      await tester.tap(find.byKey(const Key('delete-reported-k1')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Видалити коментар'));
      await tester.pumpAndSettle();

      expect(comments.deleted, ['1/p1/k1']);
    });

    testWidgets('should remove a blocked member once confirmed', (
      tester,
    ) async {
      await show(tester);

      await tester.ensureVisible(find.byKey(const Key('remove-blocked-b1')));
      await tester.tap(find.byKey(const Key('remove-blocked-b1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-destructive')));
      await tester.pumpAndSettle();

      expect(groups.removed, ['b1']);
    });
  });
}
