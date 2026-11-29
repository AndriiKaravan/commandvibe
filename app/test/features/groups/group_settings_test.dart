import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/groups/ui/group_home_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ks_core/testing.dart';

class _SettingsRepository implements GroupsRepository {
  bool likesCountOnly = false;
  bool viewerNames = true;
  bool cameraOnly = false;
  final cameraOnlySent = <bool>[];
  Object? error;
  final sent = <bool>[];
  final viewerNamesSent = <bool>[];

  @override
  Future<GroupSummary> group(String groupId) async => GroupSummary(
    id: groupId,
    name: 'Office',
    ownerUid: 'org',
    likesCountOnly: likesCountOnly,
    viewerNames: viewerNames,
    cameraOnly: cameraOnly,
  );

  @override
  Future<List<GroupMember>> members(String groupId) async => const [];

  @override
  Future<void> setLikesCountOnly(String groupId, bool value) async {
    if (error != null) throw error!;
    sent.add(value);
    likesCountOnly = value;
  }

  @override
  Future<void> setCameraOnly(String groupId, bool value) async {
    cameraOnlySent.add(value);
    cameraOnly = value;
  }

  @override
  Future<void> setViewerNames(String groupId, bool value) async {
    viewerNamesSent.add(value);
    viewerNames = value;
  }

  final languages = <String>[];

  @override
  Future<void> setLanguage(String groupId, String language) async =>
      languages.add(language);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  group('GroupSummary', () {
    test('should be false by default', () {
      const summary = GroupSummary(id: 'g', name: 'n', ownerUid: 'o');

      expect(summary.likesCountOnly, isFalse);
    });
  });

  group('GroupHomeViewModel likes-count-only switch', () {
    late _SettingsRepository repository;
    late GroupHomeViewModel viewModel;

    setUp(() {
      repository = _SettingsRepository();
      viewModel = GroupHomeViewModel(
        repository,
        FakeRealtimeClient(),
        groupId: 'g1',
        isOwner: true,
      )..start();
    });

    tearDown(() => viewModel.dispose());

    test('should read the current setting with the group', () async {
      repository.likesCountOnly = true;
      await pumpEventQueue();

      expect(viewModel.likesCountOnly, isTrue);
    });

    test('should switch it on at once and tell the server', () async {
      await pumpEventQueue();
      final pending = viewModel.setLikesCountOnly(true);

      expect(viewModel.likesCountOnly, isTrue);
      await pending;
      expect(repository.sent, [true]);
    });

    test(
      'should read and switch whether authors see who viewed their photos',
      () async {
        repository.viewerNames = false;
        await pumpEventQueue();
        expect(viewModel.viewerNames, isFalse);
        await viewModel.setViewerNames(true);
        expect(viewModel.viewerNames, isTrue);
        expect(repository.viewerNamesSent, [true]);
      },
    );

    test('should read and switch camera photos only', () async {
      await pumpEventQueue();
      expect(viewModel.cameraOnly, isFalse);
      await viewModel.setCameraOnly(true);
      expect(viewModel.cameraOnly, isTrue);
      expect(repository.cameraOnlySent, [true]);
    });

    test('should switch it back off', () async {
      repository.likesCountOnly = true;
      await pumpEventQueue();
      await viewModel.setLikesCountOnly(false);

      expect(viewModel.likesCountOnly, isFalse);
      expect(repository.sent, [false]);
    });

    test('should roll the switch back when the server refuses', () async {
      await pumpEventQueue();
      repository.error = NetworkException('offline');
      await viewModel.setLikesCountOnly(true);

      expect(viewModel.likesCountOnly, isFalse);
      expect(viewModel.loadFailed, isTrue);
    });

    test('should switch the group language and tell the server', () async {
      await viewModel.setLanguage('en');

      expect(viewModel.language, 'en');
      expect(repository.languages, ['en']);
    });
  });
}
