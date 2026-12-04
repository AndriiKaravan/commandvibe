import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/groups/data/retention_repository.dart';
import 'package:commandvibe/features/groups/ui/delete_account_view_model.dart';
import 'package:commandvibe/features/groups/ui/group_deletion_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _Retention implements RetentionRepository {
  Object? error;
  final calls = <String>[];

  @override
  Future<DateTime> requestDeletion(String groupId) async {
    calls.add('request:$groupId');
    if (error != null) throw error!;
    return DateTime(2026, 12);
  }

  @override
  Future<void> cancelDeletion(String groupId) async {
    calls.add('cancel:$groupId');
    if (error != null) throw error!;
  }

  @override
  Future<void> deleteAccount() async {
    calls.add('account');
    if (error != null) throw error!;
  }
}

class _Groups implements GroupsRepository {
  Object? error;

  @override
  Future<List<OwnedGroup>> owned() async {
    if (error != null) throw error!;
    return _owned;
  }

  static const _owned = [
    OwnedGroup(id: 'g1', name: 'Office', status: 'active', activeMembers: 3),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  group('GroupDeletionViewModel', () {
    test(
      'should ask the server, then let the screen read the group again',
      () async {
        final retention = _Retention();
        var reloads = 0;
        final model = GroupDeletionViewModel(
          retention,
          groupId: 'g1',
          onChanged: () async => reloads++,
        );
        await model.request();

        expect(retention.calls, ['request:g1']);
        expect(reloads, 1);
        expect(model.failed, isFalse);
      },
    );

    test('should report a refused request and not reload', () async {
      final retention = _Retention()..error = ApiException(403);
      var reloads = 0;
      final model = GroupDeletionViewModel(
        retention,
        groupId: 'g1',
        onChanged: () async => reloads++,
      );
      await model.cancel();

      expect(model.failed, isTrue);
      expect(reloads, 0);
    });
  });

  group('DeleteAccountViewModel', () {
    test('should list the groups that will disappear', () async {
      final model = DeleteAccountViewModel(
        _Groups(),
        _Retention(),
        endSession: () async {},
      );
      await model.load();

      expect(model.groups.map((g) => g.name), ['Office']);
    });

    test('should sign out after the account is erased', () async {
      var ended = false;
      final model = DeleteAccountViewModel(
        _Groups(),
        _Retention(),
        endSession: () async => ended = true,
      );

      expect(await model.delete(), isTrue);
      expect(ended, isTrue);
    });

    test('should keep the session when the server refuses', () async {
      var ended = false;
      final model = DeleteAccountViewModel(
        _Groups(),
        _Retention()..error = ApiException(500),
        endSession: () async => ended = true,
      );

      expect(await model.delete(), isFalse);
      expect(model.failed, isTrue);
      expect(ended, isFalse);
    });

    test(
      'should not claim there are no groups when the list did not load',
      () async {
        final model = DeleteAccountViewModel(
          _Groups()..error = NetworkException('offline'),
          _Retention(),
          endSession: () async {},
        );

        await model.load();

        expect(model.listed, isFalse);
      },
    );

    test(
      'should revoke the Apple sign-in before erasing the account',
      () async {
        final retention = _Retention();
        final model = DeleteAccountViewModel(
          _Groups(),
          retention,
          endSession: () async {},
          revokeAppleSignIn: () async => retention.calls.add('revoke'),
        );

        expect(await model.delete(), isTrue);
        expect(retention.calls, ['revoke', 'account']);
      },
    );

    test('should erase the account even when the revoke fails', () async {
      final retention = _Retention();
      final model = DeleteAccountViewModel(
        _Groups(),
        retention,
        endSession: () async {},
        revokeAppleSignIn: () async => throw StateError('no key'),
      );

      expect(await model.delete(), isTrue);
      expect(retention.calls, ['account']);
    });

    test('should report the list as loaded once the server answered', () async {
      final model = DeleteAccountViewModel(
        _Groups(),
        _Retention(),
        endSession: () async {},
      );

      await model.load();

      expect(model.listed, isTrue);
    });
  });
}
