import 'dart:convert';

import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/features/groups/data/chat_webhook_repository.dart';
import 'package:commandvibe/features/groups/ui/chat_webhook_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../core/api_client_test.dart' show MemorySessionStore;
import '../photos/photos_widgets_test.dart' show app;

const _slack = 'https://hooks.slack.com/services/T000/B000/secretXYZ';

/// A repository the card talks to; it remembers what it was asked.
class FakeChatWebhookRepository implements ChatWebhookRepository {
  FakeChatWebhookRepository({this.state = const ChatWebhookState()});

  ChatWebhookState? state;
  final saved = <(WebhookKind, String)>[];
  int tests = 0;
  int removes = 0;
  String? saveError;
  bool testFails = false;

  @override
  Future<ChatWebhookState?> load(String groupId) async => state;

  @override
  Future<ChatWebhookState> save(
    String groupId,
    WebhookKind kind,
    String url,
  ) async {
    saved.add((kind, url));
    if (saveError case final code?) {
      throw ChatWebhookRefused(code);
    }
    return state = ChatWebhookState(kind: kind, hint: 'hooks.slack.com…/tXYZ');
  }

  @override
  Future<void> sendTest(String groupId) async {
    tests++;
    if (testFails) {
      throw const ChatWebhookRefused('webhook_failed');
    }
  }

  @override
  Future<void> remove(String groupId) async {
    removes++;
    state = const ChatWebhookState();
  }
}

void main() {
  group('ApiChatWebhookRepository', () {
    late List<http.Request> seen;

    ChatWebhookRepository repository(int status, Object? body) =>
        ApiChatWebhookRepository(
          ApiClient(
            baseUri: Uri.parse('https://api.test'),
            sessionStore: MemorySessionStore(),
            client: MockClient((request) async {
              seen.add(request);
              return http.Response(
                body == null ? '' : jsonEncode(body),
                status,
                headers: {'content-type': 'application/json'},
              );
            }),
          ),
        );

    setUp(() => seen = []);

    test('should read the kind and the hint, never more', () async {
      final state = await repository(200, {
        'kind': 'teams',
        'hint': 'acme.webhook.office.com…/abcd',
      }).load('g1');
      expect(state?.kind, WebhookKind.teams);
      expect(state?.hint, 'acme.webhook.office.com…/abcd');
      expect(seen.single.url.path, '/groups/g1/chat-webhook');
    });

    test(
      'should say the feature is off when the server has no such route',
      () async {
        expect(
          await repository(404, {'message': 'Not Found'}).load('g1'),
          isNull,
        );
      },
    );

    test('should send the kind and the link to save', () async {
      await repository(200, {
        'kind': 'slack',
        'hint': 'h',
      }).save('g1', WebhookKind.slack, _slack);
      expect(seen.single.method, 'PUT');
      expect(jsonDecode(seen.single.body), {'kind': 'slack', 'url': _slack});
    });

    test('should turn a refusal into its code', () async {
      await expectLater(
        repository(400, {
          'message': 'invalid_webhook_url',
        }).save('g1', WebhookKind.slack, 'x'),
        throwsA(
          isA<ChatWebhookRefused>().having(
            (e) => e.code,
            'code',
            'invalid_webhook_url',
          ),
        ),
      );
    });
  });

  group('ChatWebhookCard', () {
    Future<void> show(
      WidgetTester tester,
      FakeChatWebhookRepository repo,
    ) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        app(ChatWebhookCard(groupId: 'g1', repository: repo)),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('should not show itself when the server has the feature off', (
      tester,
    ) async {
      await show(tester, FakeChatWebhookRepository(state: null));
      expect(find.byKey(const Key('webhook-url')), findsNothing);
      expect(find.byKey(const Key('webhook-hint')), findsNothing);
    });

    testWidgets(
      'should save the chosen service and the trimmed link, then show only its hint',
      (tester) async {
        final repo = FakeChatWebhookRepository();
        await show(tester, repo);

        await tester.enterText(
          find.byKey(const Key('webhook-url')),
          '  $_slack ',
        );
        await tester.tap(find.byKey(const Key('webhook-save')));
        await tester.pumpAndSettle();

        expect(repo.saved.single, (WebhookKind.slack, _slack));
        expect(find.textContaining('hooks.slack.com…/tXYZ'), findsOneWidget);
        expect(find.textContaining('secretXYZ'), findsNothing);
      },
    );

    testWidgets('should save a Teams link when Teams is chosen', (
      tester,
    ) async {
      final repo = FakeChatWebhookRepository();
      await show(tester, repo);
      await tester.tap(find.text('Microsoft Teams'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('webhook-url')),
        'https://a.webhook.office.com/x',
      );
      await tester.tap(find.byKey(const Key('webhook-save')));
      await tester.pumpAndSettle();
      expect(repo.saved.single.$1, WebhookKind.teams);
    });

    testWidgets('should explain a refused link under the field', (
      tester,
    ) async {
      final repo = FakeChatWebhookRepository()..saveError = 'wrong_kind';
      await show(tester, repo);
      await tester.enterText(find.byKey(const Key('webhook-url')), _slack);
      await tester.tap(find.byKey(const Key('webhook-save')));
      await tester.pumpAndSettle();
      expect(
        find.text('Це посилання іншого сервісу — оберіть його вгорі'),
        findsOneWidget,
      );
    });

    testWidgets('should send a test and say how it went', (tester) async {
      final repo = FakeChatWebhookRepository(
        state: const ChatWebhookState(
          kind: WebhookKind.slack,
          hint: 'hooks.slack.com…/tXYZ',
        ),
      );
      await show(tester, repo);

      await tester.tap(find.byKey(const Key('webhook-test')));
      await tester.pumpAndSettle();
      expect(repo.tests, 1);
      expect(
        find.text('Перевірку надіслано — подивіться в канал'),
        findsOneWidget,
      );

      repo.testFails = true;
      await tester.tap(find.byKey(const Key('webhook-test')));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(
        find.text('Не вдалося надіслати. Перевірте посилання'),
        findsOneWidget,
      );
    });

    testWidgets('should ask before turning the news off', (tester) async {
      final repo = FakeChatWebhookRepository(
        state: const ChatWebhookState(
          kind: WebhookKind.teams,
          hint: 'acme.webhook.office.com…/abcd',
        ),
      );
      await show(tester, repo);

      await tester.tap(find.byKey(const Key('webhook-remove')));
      await tester.pumpAndSettle();
      expect(repo.removes, 0);
      await tester.tap(find.text('Вимкнути').last);
      await tester.pumpAndSettle();
      expect(repo.removes, 1);
      expect(find.byKey(const Key('webhook-url')), findsOneWidget);
    });
  });
}
