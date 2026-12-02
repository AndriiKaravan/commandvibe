import 'dart:convert';

import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/core/platform/organizer_sign_in.dart';
import 'package:commandvibe/core/platform/session_store.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/features/account/data/account_linker.dart';
import 'package:commandvibe/features/account/ui/member_sign_in_view.dart';
import 'package:commandvibe/features/account/ui/member_sign_in_view_model.dart';
import 'package:commandvibe/features/welcome/welcome_view.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _SignIn implements OrganizerSignIn {
  @override
  Future<String?> google() async => 'id-token';

  @override
  Future<String?> apple() async => 'id-token';

  @override
  Future<String?> completeRedirect() async => null;

  @override
  Future<void> signOut() async {}
}

class _Pending implements PendingAccountStore {
  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String? value) async {}
}

class _Store implements SessionStore {
  StoredSession? session;

  @override
  Future<StoredSession?> read() async => session;

  @override
  Future<void> write(StoredSession value) async => session = value;

  @override
  Future<void> clear() async => session = null;
}

Widget _app(Widget home, Brightness brightness) => MaterialApp(
  locale: const Locale('uk'),
  theme: brightness == Brightness.dark
      ? AppTheme.dark(blur: false)
      : AppTheme.light(blur: false),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

MemberSignInViewModel _model(String groups) {
  final api = ApiClient(
    baseUri: Uri.parse('https://api.test'),
    sessionStore: _Store(),
    client: MockClient(
      (request) async => http.Response.bytes(
        utf8.encode(groups),
        200,
        headers: {'content-type': 'application/json'},
      ),
    ),
  );
  return MemberSignInViewModel(
    AccountLinker(_SignIn(), ApiMemberAccount(api, _Store()), _Pending()),
  );
}

const _two =
    '{"groups":[{"groupId":"g1","groupName":"Офіс","displayName":"Іра"},'
    '{"groupId":"g2","groupName":"Родина","displayName":"Мама"}]}';

void main() {
  group('MemberSignInBody', () {
    for (final brightness in Brightness.values) {
      testWidgets('should list the groups to choose from, ${brightness.name}', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final model = _model(_two);
        await tester.pumpWidget(
          _app(
            ListenableBuilder(
              listenable: model,
              builder: (context, _) =>
                  MemberSignInBody(viewModel: model, onBack: () {}),
            ),
            brightness,
          ),
        );

        await tester.tap(find.byKey(const Key('member-google')));
        await tester.pumpAndSettle();

        expect(find.text('Офіс'), findsOneWidget);
        expect(find.text('Ти там: Мама'), findsOneWidget);
        await expectLater(
          find.byType(MemberSignInBody),
          matchesGoldenFile(
            '../../goldens/member_groups_${brightness.name}.png',
          ),
        );
      });
    }

    testWidgets('should say when the account is linked nowhere', (
      tester,
    ) async {
      final model = _model('{"groups":[]}');
      await tester.pumpWidget(
        _app(
          ListenableBuilder(
            listenable: model,
            builder: (context, _) =>
                MemberSignInBody(viewModel: model, onBack: () {}),
          ),
          Brightness.light,
        ),
      );

      await tester.tap(find.byKey(const Key('member-apple')));
      await tester.pumpAndSettle();

      expect(find.textContaining('не прив\'язаний'), findsOneWidget);
    });
  });

  group('WelcomeView', () {
    testWidgets('should offer the way in for someone already playing', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const WelcomeView(), Brightness.light));

      expect(find.byKey(const Key('member-sign-in')), findsOneWidget);
    });

    testWidgets('should say why the person is here after a lost session', (
      tester,
    ) async {
      final ended = ValueNotifier(false);
      await tester.pumpWidget(
        _app(WelcomeView(sessionEnded: ended), Brightness.light),
      );
      expect(find.textContaining('Сесія завершилась'), findsNothing);

      ended.value = true;
      await tester.pump();

      expect(find.textContaining('Сесія завершилась'), findsOneWidget);
    });
  });

  group('ApiClient', () {
    test('should tell when the server ended the session', () async {
      var ended = 0;
      final store = _Store()
        ..session = const StoredSession(
          accessToken: 'a',
          refreshToken: 'r',
          expiresAt: 1,
          kind: 'member',
          groupId: 'g1',
        );
      final api = ApiClient(
        baseUri: Uri.parse('https://api.test'),
        sessionStore: store,
        onSessionRejected: () => ended++,
        client: MockClient(
          (request) async => request.url.path == '/auth/refresh'
              ? http.Response('{}', 401)
              : http.Response('{"code":"token_invalid"}', 401),
        ),
      );

      await expectLater(api.get('/me'), throwsA(anything));

      expect(ended, 1);
      expect(store.session, isNull);
    });
  });
}
