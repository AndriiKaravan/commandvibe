import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/platform/organizer_sign_in.dart';
import 'package:commandvibe/features/account/data/account_linker.dart';
import 'package:commandvibe/features/account/ui/account_link_view_model.dart';
import 'package:commandvibe/features/join/data/join_repository.dart';
import 'package:commandvibe/features/organizer_auth/data/organizer_auth_repository.dart'
    show SignInMethod;
import 'package:commandvibe/features/account/ui/account_link_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _SignIn implements OrganizerSignIn {
  Object? error;

  @override
  Future<String?> google() async {
    if (error != null) {
      throw error!;
    }
    return 'id-token';
  }

  @override
  Future<String?> apple() => google();

  @override
  Future<String?> completeRedirect() async => null;

  @override
  Future<void> signOut() async {}
}

class _Api implements MemberAccountApi {
  @override
  Future<List<AccountGroup>> groups(String idToken) async => const [];

  @override
  Future<JoinedMember> enter(String idToken, String groupId) =>
      throw UnimplementedError();

  AccountProvider? provider;
  Object? linkError;
  Object? signInError;

  @override
  Future<AccountProvider?> linked(String groupId) async => provider;

  @override
  Future<void> link(String groupId, String idToken) async {
    if (linkError != null) {
      throw linkError!;
    }
    provider = AccountProvider.google;
  }

  @override
  Future<void> unlink(String groupId) async => provider = null;

  @override
  Future<JoinedMember> signIn(String token, String idToken) async {
    if (signInError != null) {
      throw signInError!;
    }
    return const JoinedMember(
      id: 'm1',
      groupId: 'g1',
      displayName: 'Ira',
      status: 'active',
    );
  }
}

class _Pending implements PendingAccountStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String? next) async => value = next;
}

void main() {
  late _SignIn signIn;
  late _Api api;
  late AccountLinker linker;

  setUp(() {
    signIn = _SignIn();
    api = _Api();
    linker = AccountLinker(signIn, api, _Pending());
  });

  group('AccountLinkViewModel', () {
    test('should show the linked account, link one and unlink it', () async {
      final viewModel = AccountLinkViewModel(linker, api, groupId: 'g1');
      await viewModel.load();
      expect(viewModel.provider, isNull);
      await viewModel.link(SignInMethod.google);
      expect(viewModel.provider, AccountProvider.google);
      await viewModel.unlink();
      expect(viewModel.provider, isNull);
    });

    test(
      'should say the account belongs to someone else, and stay quiet when the window is closed',
      () async {
        final viewModel = AccountLinkViewModel(linker, api, groupId: 'g1');
        api.linkError = ApiException(409, code: 'account_taken');
        await viewModel.link(SignInMethod.google);
        expect(viewModel.message, AccountLinkMessage.taken);

        signIn.error = const SignInCancelled();
        await viewModel.link(SignInMethod.google);
        expect(viewModel.message, isNull);
      },
    );
  });

  group('AccountSignInViewModel', () {
    test(
      'should sign in, or say the account is not linked to this game',
      () async {
        final viewModel = AccountSignInViewModel(linker, token: 't1');
        await viewModel.signIn(SignInMethod.google);
        expect(viewModel.member?.id, 'm1');

        api.signInError = ApiException(404, code: 'account_unlinked');
        await viewModel.signIn(SignInMethod.google);
        expect(viewModel.message, AccountLinkMessage.unlinked);
      },
    );
  });

  group('AccountLinkCardBody', () {
    testWidgets(
      'should offer both accounts, then show the linked one with a way to unlink',
      (tester) async {
        final viewModel = AccountLinkViewModel(linker, api, groupId: 'g1');
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('uk'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: AccountLinkCardBody(viewModel: viewModel),
              ),
            ),
          ),
        );
        expect(find.text('Прив\'язати Google'), findsOneWidget);
        expect(find.text('Прив\'язати Apple'), findsOneWidget);
        await tester.tap(find.byKey(const Key('link-google')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Прив\'язано Google'), findsOneWidget);
        await tester.tap(find.byKey(const Key('unlink-account')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('link-google')), findsOneWidget);
      },
    );
  });
}
