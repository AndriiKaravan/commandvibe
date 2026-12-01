import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/features/join/data/join_repository.dart';
import 'package:commandvibe/features/join/ui/join_view.dart';
import 'package:commandvibe/features/join/ui/join_view_model.dart';
import 'package:commandvibe/features/join/ui/returning_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeJoinRepository implements JoinRepository {
  Object? previewError;
  Object? joinError;
  Object? returningError;
  String? personalName;
  int returningCalls = 0;
  String memberStatus = 'active';
  final List<String> joinedNames = [];
  final List<String?> consentVersions = [];

  @override
  Future<InvitePreview> preview(String token) async {
    if (previewError != null) throw previewError!;
    return InvitePreview(
      groupName: 'Office',
      memberCount: 3,
      approveNew: false,
      personalName: personalName,
    );
  }

  @override
  Future<JoinedMember> join(
    String token,
    String displayName, {
    String? consentVersion,
  }) async {
    if (joinError != null) throw joinError!;
    joinedNames.add(displayName);
    consentVersions.add(consentVersion);
    return JoinedMember(
      id: 'm1',
      groupId: 'g1',
      displayName: displayName,
      status: memberStatus,
    );
  }

  @override
  Future<JoinedMember> returning(
    String token,
    String displayName,
    String pin,
  ) async {
    returningCalls++;
    if (returningError != null) throw returningError!;
    return JoinedMember(
      id: 'm1',
      groupId: 'g1',
      displayName: displayName,
      status: 'active',
    );
  }

  @override
  Future<void> setPin(String pin) async {}

  @override
  Future<String> myStatus() async => memberStatus;
}

void main() {
  ownLinkTests();
  group('JoinViewModel', () {
    late FakeJoinRepository repository;
    late JoinViewModel viewModel;

    setUp(() {
      repository = FakeJoinRepository();
      viewModel = JoinViewModel(repository, token: 'token-1234567890abcd')
        ..setConsent(true);
    });

    test(
      'should sign a known Telegram user straight in without asking the name',
      () async {
        final telegram = JoinViewModel(
          repository,
          token: 'token-1234567890abcd',
          telegramSignIn: (token) async => const JoinedMember(
            id: 'm9',
            groupId: 'g1',
            displayName: 'Ira',
            status: 'active',
          ),
        );
        await telegram.load();

        expect(telegram.status, JoinStatus.joined);
        expect(telegram.member?.id, 'm9');
        expect(repository.joinedNames, isEmpty);
      },
    );

    test(
      'should still show the name form when the Telegram sign-in fails',
      () async {
        final telegram = JoinViewModel(
          repository,
          token: 'token-1234567890abcd',
          telegramSignIn: (token) async => throw ApiException(401),
        );
        await telegram.load();

        expect(telegram.status, JoinStatus.ready);
      },
    );

    test(
      'should show the name form when Telegram does not know the user yet',
      () async {
        final telegram = JoinViewModel(
          repository,
          token: 'token-1234567890abcd',
          telegramSignIn: (token) async => null,
        );
        await telegram.load();

        expect(telegram.status, JoinStatus.ready);
      },
    );

    test('should not join until the person has agreed', () async {
      final unagreed = JoinViewModel(repository, token: 'token-1234567890abcd');
      await unagreed.load();
      await unagreed.submit('Ira');

      expect(unagreed.status, JoinStatus.consentRequired);
      expect(repository.joinedNames, isEmpty);
    });

    test(
      'should send the version of the consent the person accepted',
      () async {
        await viewModel.load();
        await viewModel.submit('Ira');

        expect(repository.consentVersions, ['2026-12']);
      },
    );

    test('should show the group name after loading the preview', () async {
      await viewModel.load();
      expect(viewModel.status, JoinStatus.ready);
      expect(viewModel.groupName, 'Office');
      expect(viewModel.memberCount, 3);
    });

    test('should show closed on 410', () async {
      repository.previewError = ApiException(410, code: 'invite_closed');
      await viewModel.load();
      expect(viewModel.status, JoinStatus.closed);
    });

    test('should show nameTaken on 409', () async {
      await viewModel.load();
      repository.joinError = ApiException(409, code: 'name_taken');
      await viewModel.submit('Olena');
      expect(viewModel.status, JoinStatus.nameTaken);
    });

    test('should tell a taken Telegram apart from a taken name', () async {
      await viewModel.load();
      repository.joinError = ApiException(409, code: 'telegram_taken');
      await viewModel.submit('Olena');
      expect(viewModel.status, JoinStatus.telegramTaken);
    });

    test('should show full when the group has no places', () async {
      await viewModel.load();
      repository.joinError = ApiException(422, code: 'group_full');
      await viewModel.submit('Olena');
      expect(viewModel.status, JoinStatus.full);
    });

    test('should show pending when the server returns pending', () async {
      await viewModel.load();
      repository.memberStatus = 'pending';
      await viewModel.submit('Olena');
      expect(viewModel.status, JoinStatus.pending);
    });

    test('should join with a trimmed name', () async {
      await viewModel.load();
      await viewModel.submit('  Olena  ');
      expect(viewModel.status, JoinStatus.joined);
      expect(repository.joinedNames, ['Olena']);
      expect(viewModel.member?.groupId, 'g1');
    });

    test('should join under the name of a personal link', () async {
      repository.personalName = 'Олена';
      await viewModel.load();

      expect(viewModel.personalName, 'Олена');
      viewModel.setConsent(true);
      await viewModel.submit('');

      expect(repository.joinedNames, ['Олена']);
    });

    test('should say a used personal link is used', () async {
      await viewModel.load();
      viewModel.setConsent(true);
      repository.joinError = ApiException(410, code: 'personal_link_used');
      await viewModel.submit('Olena');

      expect(viewModel.status, JoinStatus.personalUsed);
    });

    test('should refuse an empty name without calling the server', () async {
      await viewModel.load();
      await viewModel.submit('   ');
      expect(viewModel.status, JoinStatus.invalidName);
      expect(viewModel.nameProblem, FieldProblem.empty);
      expect(repository.joinedNames, isEmpty);
    });

    test('should say a name over 40 characters is too long', () async {
      await viewModel.load();
      await viewModel.submit('a' * 41);
      expect(viewModel.nameProblem, FieldProblem.tooLong);
      expect(repository.joinedNames, isEmpty);
    });

    test(
      'should not let an organizer replace their session by joining their own link',
      () async {
        final organizerView = JoinViewModel(
          repository,
          token: 'token-1234567890abcd',
          isOrganizerSignedIn: () async => true,
        );
        await organizerView.load();
        expect(organizerView.status, JoinStatus.organizerSignedIn);
        await organizerView.submit('Olena');
        expect(repository.joinedNames, isEmpty);
      },
    );

    test('should report a network failure', () async {
      repository.previewError = NetworkException('offline');
      await viewModel.load();
      expect(viewModel.status, JoinStatus.networkError);
    });
  });

  group('ReturningViewModel', () {
    late FakeJoinRepository repository;
    late ReturningViewModel viewModel;

    setUp(() {
      repository = FakeJoinRepository();
      viewModel = ReturningViewModel(repository, token: 'token-1234567890abcd');
    });

    test('should show attempts left after a wrong PIN', () async {
      repository.returningError = ApiException(
        401,
        code: 'wrong_pin',
        details: {'attemptsLeft': 3},
      );
      await viewModel.submit('Olena', '0000');
      expect(viewModel.status, ReturningStatus.wrongPin);
      expect(viewModel.attemptsLeft, 3);
    });

    test('should show the lock in whole minutes', () async {
      repository.returningError = ApiException(
        429,
        code: 'pin_locked',
        details: {'retryAfterSeconds': 850},
      );
      await viewModel.submit('Olena', '0000');
      expect(viewModel.status, ReturningStatus.locked);
      expect(viewModel.lockedMinutes, 15);
    });

    test('should say the Telegram is already in the group', () async {
      repository.returningError = ApiException(409, code: 'telegram_taken');
      await viewModel.submit('Olena', '1234');
      expect(viewModel.status, ReturningStatus.telegramTaken);
    });

    test('should reject a PIN that is not 4 digits locally', () async {
      await viewModel.submit('Olena', '12a');
      expect(viewModel.status, ReturningStatus.invalid);
      expect(viewModel.pinProblem, FieldProblem.pinFormat);
      expect(repository.returningCalls, 0);
    });

    test('should not send an empty name or PIN', () async {
      await viewModel.submit('   ', '');

      expect(viewModel.status, ReturningStatus.invalid);
      expect(viewModel.nameProblem, FieldProblem.empty);
      expect(viewModel.pinProblem, FieldProblem.empty);
      expect(repository.returningCalls, 0);
    });

    test('should clear the field errors once the form is fixed', () async {
      await viewModel.submit('', '1234');
      await viewModel.submit('Olena', '1234');

      expect(viewModel.nameProblem, isNull);
      expect(viewModel.status, ReturningStatus.signedIn);
    });

    test('should show the server refusing the name as a name error', () async {
      repository.returningError = ApiException(422, code: 'invalid_name');
      await viewModel.submit('Olena', '1234');

      expect(viewModel.status, ReturningStatus.invalidName);
    });

    test('should sign in with the right PIN', () async {
      await viewModel.submit('Olena', '1234');
      expect(viewModel.status, ReturningStatus.signedIn);
      expect(viewModel.member?.id, 'm1');
    });
  });
}

void ownLinkTests() {
  group('ownLinkTarget', () {
    test(
      'should open the group of the link even when the organizer has several',
      () {
        expect(ownLinkTarget(linkGroupId: 'g2', sessionGroupId: 'g1'), '/g/g2');
      },
    );

    test(
      'should lead to the list of groups, not to a new group, when no group is known',
      () {
        expect(ownLinkTarget(), '/org/groups');
      },
    );

    test('should fall back to the group of the session', () {
      expect(ownLinkTarget(sessionGroupId: 'g1'), '/g/g1');
    });
  });
}
