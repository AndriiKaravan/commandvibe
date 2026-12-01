import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/groups/ui/create_group_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeGroupsRepository implements GroupsRepository {
  CreateGroupRequest? lastRequest;
  Object? error;

  @override
  Future<CreatedGroup> create(CreateGroupRequest request) async {
    if (error != null) throw error!;
    lastRequest = request;
    return const CreatedGroup(
      groupId: 'g1',
      name: 'Office',
      inviteUrl: 'https://app.test/j/abc',
    );
  }

  @override
  Future<String?> currentInvite(String groupId) => throw UnimplementedError();

  @override
  Future<String> rotateInvite(String groupId) => throw UnimplementedError();

  @override
  Future<void> setViewerNames(String groupId, bool value) async {}

  @override
  Future<void> setCameraOnly(String groupId, bool value) async {}

  @override
  Future<void> setLikesCountOnly(String groupId, bool value) =>
      throw UnimplementedError();

  @override
  Future<void> setLanguage(String groupId, String language) =>
      throw UnimplementedError();

  @override
  Future<List<({String name, String url})>> createPersonalLinks(
    String groupId,
    List<String> names,
  ) => throw UnimplementedError();

  @override
  Future<List<({String name, bool used})>> personalLinks(String groupId) =>
      throw UnimplementedError();

  @override
  Future<void> setAvatar(String groupId, String? avatar) =>
      throw UnimplementedError();

  @override
  Future<List<OwnedGroup>> owned() => throw UnimplementedError();

  @override
  Future<GroupSummary> group(String groupId) => throw UnimplementedError();

  @override
  Future<List<GroupMember>> members(String groupId) =>
      throw UnimplementedError();

  @override
  Future<void> approve(String groupId, String memberId) =>
      throw UnimplementedError();

  @override
  Future<void> remove(String groupId, String memberId) =>
      throw UnimplementedError();

  @override
  Future<void> deleteMyData(String groupId) => throw UnimplementedError();
}

void main() {
  group('CreateGroupViewModel', () {
    late FakeGroupsRepository repository;
    late CreateGroupViewModel viewModel;

    setUp(() {
      repository = FakeGroupsRepository();
      viewModel = CreateGroupViewModel(
        repository,
        timezone: () async => 'Europe/Kyiv',
      );
    });

    test('should start Secret Santa for the new group when asked', () async {
      final started = <String>[];
      final withSanta = CreateGroupViewModel(
        repository,
        timezone: () async => 'Europe/Kyiv',
        enableSanta: (groupId) async => started.add(groupId),
      )..setSanta(true);

      await withSanta.create('Office');

      expect(started, [withSanta.created!.groupId]);
    });

    test('should keep the new group when starting Santa fails', () async {
      final withSanta = CreateGroupViewModel(
        repository,
        timezone: () async => 'Europe/Kyiv',
        enableSanta: (_) async => throw ApiException(500),
      )..setSanta(true);

      await withSanta.create('Office');

      expect(withSanta.created, isNotNull);
      expect(withSanta.error, isNull);
    });

    test('should leave Santa off unless switched on', () async {
      final started = <String>[];
      final plain = CreateGroupViewModel(
        repository,
        timezone: () async => 'Europe/Kyiv',
        enableSanta: (groupId) async => started.add(groupId),
      );

      await plain.create('Office');

      expect(plain.santa, isFalse);
      expect(started, isEmpty);
    });

    test('should default playsToo to true and approveNew to false', () {
      expect(viewModel.playsToo, isTrue);
      expect(viewModel.approveNew, isFalse);
    });

    test('should send the device time zone and the switches', () async {
      viewModel
        ..playsToo = false
        ..approveNew = true;
      await viewModel.create(' Office ');
      expect(
        repository.lastRequest,
        const CreateGroupRequest(
          name: 'Office',
          timezone: 'Europe/Kyiv',
          playsToo: false,
          approveNew: true,
        ),
      );
      expect(viewModel.created?.inviteUrl, 'https://app.test/j/abc');
    });

    test('should create the group in the organizer language', () async {
      await viewModel.create('Office', language: 'en');
      expect(repository.lastRequest?.language, 'en');
    });

    test('should not call the server for an empty name', () async {
      await viewModel.create('  ');
      expect(repository.lastRequest, isNull);
      expect(viewModel.error, CreateGroupError.invalidName);
      expect(viewModel.nameProblem, FieldProblem.empty);
    });

    test('should not send a name over 60 characters', () async {
      await viewModel.create('a' * 61);
      expect(repository.lastRequest, isNull);
      expect(viewModel.nameProblem, FieldProblem.tooLong);
    });

    test('should show the server refusing the name as a name error', () async {
      repository.error = ApiException(400, code: 'invalid_name');
      await viewModel.create('Office');
      expect(viewModel.error, CreateGroupError.invalidName);
    });

    test('should report a server failure', () async {
      repository.error = ApiException(500);
      await viewModel.create('Office');
      expect(viewModel.error, CreateGroupError.failed);
      expect(viewModel.isBusy, isFalse);
    });
  });
}
