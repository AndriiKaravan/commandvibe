import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/features/comments/data/comments_models.dart';
import 'package:commandvibe/features/comments/data/comments_repository.dart';
import 'package:commandvibe/features/comments/ui/comments_view_model.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/features/reports/data/blocks_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ks_core/ks_core.dart';
import 'package:ks_core/testing.dart';

CommentItem _comment(String id, String text, {bool mine = false}) =>
    CommentItem(
      id: id,
      memberId: mine ? 'me' : 'other',
      displayName: mine ? 'Я' : 'Інший',
      text: text,
      createdAt: DateTime.utc(2026, 12, 2, 8),
      mine: mine,
      canEdit: mine,
      canDelete: mine,
    );

class _FakeComments implements CommentsRepository {
  final stored = <CommentItem>[];
  final added = <String>[];
  final deleted = <String>[];
  final edited = <(String, String)>[];
  Object? error;
  Object? editError;
  int lists = 0;

  @override
  Future<List<CommentItem>> list(
    String groupId,
    int dayIndex,
    String authorMemberId,
  ) async {
    lists++;
    if (error != null) throw error!;
    return List.of(stored);
  }

  @override
  Future<CommentItem> add(
    String groupId,
    int dayIndex,
    String authorMemberId,
    String text,
  ) async {
    if (error != null) throw error!;
    added.add(text);
    final item = _comment('c${added.length}', text, mine: true);
    stored.add(item);
    return item;
  }

  @override
  Future<CommentItem> edit(
    String groupId,
    int dayIndex,
    String authorMemberId,
    String commentId,
    String text,
  ) async {
    if (editError != null) throw editError!;
    if (error != null) throw error!;
    edited.add((commentId, text));
    final index = stored.indexWhere((c) => c.id == commentId);
    stored[index] = _comment(commentId, text, mine: true);
    return stored[index];
  }

  @override
  Future<void> delete(
    String groupId,
    int dayIndex,
    String authorMemberId,
    String commentId,
  ) async {
    if (error != null) throw error!;
    deleted.add(commentId);
    stored.removeWhere((c) => c.id == commentId);
  }

  final reported = <String>[];

  @override
  Future<void> report(
    String groupId,
    int dayIndex,
    String authorMemberId,
    String commentId,
    ComplaintReason reason,
  ) async {
    if (error != null) throw error!;
    reported.add('$commentId:${reason.name}');
  }
}

class _FakeBlocks implements BlocksRepository {
  final blocked = <String>[];
  Object? error;

  @override
  Stream<String> get changes => const Stream.empty();

  @override
  Future<Set<String>> blockedIn(String groupId) async => blocked.toSet();

  @override
  Future<void> block(String groupId, String memberId) async {
    if (error != null) throw error!;
    blocked.add(memberId);
  }

  @override
  Future<void> unblock(String groupId, String memberId) async =>
      blocked.remove(memberId);
}

RealtimeEvent _event(String type) => RealtimeEvent(
  topic: 'group:g1',
  type: type,
  data: const {'dayIndex': 0, 'memberId': 'author'},
  id: 'e-$type',
  serverTime: DateTime.utc(2026, 12),
);

void main() {
  group('CommentsViewModel', () {
    late _FakeComments repository;
    late FakeRealtimeClient realtime;
    late CommentsViewModel viewModel;
    late _FakeBlocks blocks;

    setUp(() {
      repository = _FakeComments();
      realtime = FakeRealtimeClient();
      blocks = _FakeBlocks();
      viewModel = CommentsViewModel(
        repository,
        realtime,
        groupId: 'g1',
        dayIndex: 0,
        authorMemberId: 'author',
        blocks: blocks,
      )..start();
    });

    test('should report a comment with the chosen reason', () async {
      expect(
        await viewModel.report('c1', ComplaintReason.inappropriate),
        isTrue,
      );

      expect(repository.reported, ['c1:inappropriate']);
    });

    test('should say a report failed when the server refuses it', () async {
      repository.error = ApiException(422, code: 'own_comment');

      expect(await viewModel.report('c1', ComplaintReason.other), isFalse);
    });

    test('should block the writer and reload without their comments', () async {
      repository.stored.add(_comment('c0', 'Привіт'));
      await viewModel.reload();
      repository.stored.clear();

      expect(await viewModel.block('other'), isTrue);

      expect(blocks.blocked, ['other']);
      expect(viewModel.items, isEmpty);
    });

    test('should say a block failed when the network is down', () async {
      blocks.error = NetworkException('offline');

      expect(await viewModel.block('other'), isFalse);
    });

    tearDown(() => viewModel.dispose());

    test('should load the comments when the topic is confirmed', () async {
      repository.stored.add(_comment('c0', 'Привіт'));
      await pumpEventQueue();
      realtime.emitTopicResync('group:g1');
      await pumpEventQueue();

      expect(viewModel.items.map((c) => c.text), ['Привіт']);
      expect(viewModel.isLoaded, isTrue);
    });

    test('should send a trimmed comment and show it', () async {
      await pumpEventQueue();
      expect(await viewModel.send('  Гарно!  '), isTrue);

      expect(repository.added, ['Гарно!']);
      expect(viewModel.items.map((c) => c.text), ['Гарно!']);
      expect(viewModel.error, isNull);
    });

    test('should not send an empty or blank comment', () async {
      await pumpEventQueue();
      expect(await viewModel.send(''), isFalse);
      expect(await viewModel.send('   \n '), isFalse);

      expect(repository.added, isEmpty);
      expect(viewModel.error, CommentError.empty);
    });

    test(
      'should refuse a comment over 500 characters without asking the server, counting emoji once',
      () async {
        await pumpEventQueue();
        await viewModel.send('я' * 501);
        expect(repository.added, isEmpty);
        expect(viewModel.error, CommentError.tooLong);

        await viewModel.send('😀' * 500);
        expect(repository.added, hasLength(1));
        expect(viewModel.error, isNull);
      },
    );

    test('should clear the error after a good send', () async {
      await pumpEventQueue();
      await viewModel.send('');
      await viewModel.send('ok');

      expect(viewModel.error, isNull);
    });

    test('should flag a failed send and keep what was there', () async {
      repository.stored.add(_comment('c0', 'старе'));
      await pumpEventQueue();
      realtime.emitTopicResync('group:g1');
      await pumpEventQueue();
      repository.error = NetworkException('offline');
      expect(await viewModel.send('нове'), isFalse);

      expect(viewModel.error, CommentError.failed);
      expect(viewModel.items.map((c) => c.text), ['старе']);
    });

    test('should delete a comment and drop it from the list', () async {
      repository.stored.add(_comment('c0', 'моє', mine: true));
      await pumpEventQueue();
      realtime.emitTopicResync('group:g1');
      await pumpEventQueue();
      await viewModel.delete('c0');

      expect(repository.deleted, ['c0']);
      expect(viewModel.items, isEmpty);
    });

    test('should edit a trimmed text and show it', () async {
      repository.stored.add(_comment('c0', 'старе', mine: true));
      await pumpEventQueue();
      realtime.emitTopicResync('group:g1');
      await pumpEventQueue();

      expect(await viewModel.edit('c0', '  нове  '), isNull);

      expect(repository.edited, [('c0', 'нове')]);
      expect(viewModel.items.map((c) => c.text), ['нове']);
    });

    test(
      'should refuse an empty or too long edit without asking the server',
      () async {
        expect(await viewModel.edit('c0', '   '), CommentError.empty);
        expect(
          await viewModel.edit('c0', 'я' * (maxCommentLength + 1)),
          CommentError.tooLong,
        );
        expect(repository.edited, isEmpty);
      },
    );

    test('should say an edit failed when the server errors', () async {
      repository.error = ApiException(500);

      expect(await viewModel.edit('c0', 'нове'), CommentError.failed);
    });

    test(
      'should reload and say it is gone when the comment vanished meanwhile',
      () async {
        repository.stored.add(_comment('c0', 'старе', mine: true));
        await pumpEventQueue();
        realtime.emitTopicResync('group:g1');
        await pumpEventQueue();
        repository.stored.clear();
        repository.editError = ApiException(404);

        expect(await viewModel.edit('c0', 'нове'), CommentError.gone);

        expect(viewModel.items, isEmpty);
      },
    );

    test('should reload when someone edits a comment', () async {
      repository.stored.add(_comment('c0', 'старе'));
      await pumpEventQueue();
      realtime.emitTopicResync('group:g1');
      await pumpEventQueue();
      repository.stored[0] = _comment('c0', 'виправлене');
      realtime.emit(_event('comment.edited'));
      await pumpEventQueue();

      expect(viewModel.items.map((c) => c.text), ['виправлене']);
    });

    test('should reload when someone else comments or deletes', () async {
      await pumpEventQueue();
      realtime.emitTopicResync('group:g1');
      await pumpEventQueue();
      final before = repository.lists;
      repository.stored.add(_comment('c9', 'від іншого'));
      realtime.emit(_event('comment.created'));
      await pumpEventQueue();

      expect(repository.lists, greaterThan(before));
      expect(viewModel.items.map((c) => c.text), ['від іншого']);
    });

    test('should ignore a second send while the first is on its way', () async {
      await pumpEventQueue();
      final first = viewModel.send('один');
      final second = viewModel.send('два');
      await Future.wait([first, second]);

      expect(repository.added, ['один']);
    });
  });
}
