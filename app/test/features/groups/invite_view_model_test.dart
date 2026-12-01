import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/groups/ui/invite_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _RotatingRepository implements GroupsRepository {
  int rotations = 0;
  Object? error;
  String? current;

  @override
  Future<String?> currentInvite(String groupId) async {
    if (error != null) throw error!;
    return current;
  }

  @override
  Future<String> rotateInvite(String groupId) async {
    if (error != null) throw error!;
    rotations++;
    return 'https://app.test/j/new-$groupId';
  }

  @override
  Future<GroupSummary> group(String groupId) async =>
      GroupSummary(id: groupId, name: 'Відділ продажів', ownerUid: 'o');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  group('InviteViewModel', () {
    late _RotatingRepository repository;
    late InviteViewModel viewModel;

    setUp(() {
      repository = _RotatingRepository();
      viewModel = InviteViewModel(repository, groupId: 'g1');
    });

    tearDown(() => viewModel.dispose());

    test('should show the current link without replacing it', () async {
      repository.current = 'https://app.test/j/stable';

      await viewModel.load();

      expect(viewModel.inviteUrl, 'https://app.test/j/stable');
      expect(viewModel.groupName, 'Відділ продажів');
      expect(viewModel.isLoading, isFalse);
      expect(repository.rotations, 0);
    });

    test(
      'should offer a new link when there is no current one to show',
      () async {
        repository.current = null;

        await viewModel.load();

        expect(viewModel.inviteUrl, isNull);
        expect(viewModel.isLoading, isFalse);
      },
    );

    test(
      'should say the link could not be read instead of offering a new one',
      () async {
        repository.error = NetworkException('offline');

        await viewModel.load();

        expect(viewModel.inviteUrl, isNull);
        expect(viewModel.isLoading, isFalse);
        expect(viewModel.loadFailed, isTrue);
      },
    );

    test('should show the link after a retry', () async {
      repository.error = NetworkException('offline');
      await viewModel.load();
      repository.error = null;
      repository.current = 'https://app.test/j/stable';

      await viewModel.load();

      expect(viewModel.loadFailed, isFalse);
      expect(viewModel.inviteUrl, 'https://app.test/j/stable');
    });

    test('should replace the shown link when a new one is made', () async {
      repository.current = 'https://app.test/j/stable';
      await viewModel.load();

      await viewModel.rotate();

      expect(viewModel.inviteUrl, 'https://app.test/j/new-g1');
    });

    test('should not replace the link until asked', () {
      expect(viewModel.inviteUrl, isNull);
      expect(repository.rotations, 0);
    });

    test('should expose the new link after rotating', () async {
      await viewModel.rotate();

      expect(viewModel.inviteUrl, 'https://app.test/j/new-g1');
      expect(viewModel.failed, isFalse);
    });

    test('should know the group name for the printable code', () async {
      await viewModel.rotate();

      expect(viewModel.groupName, 'Відділ продажів');
    });

    test('should report a failure and allow another try', () async {
      repository.error = NetworkException('offline');
      await viewModel.rotate();
      expect(viewModel.failed, isTrue);
      expect(viewModel.inviteUrl, isNull);

      repository.error = null;
      await viewModel.rotate();
      expect(viewModel.failed, isFalse);
      expect(viewModel.inviteUrl, isNotNull);
    });

    test('should ignore a second tap while the first is running', () async {
      final first = viewModel.rotate();
      final second = viewModel.rotate();
      await Future.wait([first, second]);

      expect(repository.rotations, 1);
    });
  });
}
