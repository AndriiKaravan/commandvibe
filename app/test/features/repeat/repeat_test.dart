import 'dart:convert';

import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/core/platform/session_store.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/repeat/data/repeat_repository.dart';
import 'package:commandvibe/features/repeat/ui/next_game_notice.dart';
import 'package:commandvibe/features/repeat/ui/repeat_game_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Store implements SessionStore {
  StoredSession? written;

  @override
  Future<StoredSession?> read() async => written;

  @override
  Future<void> write(StoredSession value) async => written = value;

  @override
  Future<void> clear() async {}
}

ApiClient _api(
  Map<String, dynamic> answer,
  List<http.Request> sent, {
  SessionStore? store,
}) => ApiClient(
  baseUri: Uri.parse('https://api.test'),
  sessionStore: store ?? _Store(),
  client: MockClient((request) async {
    sent.add(request);
    return http.Response(
      jsonEncode(answer),
      201,
      headers: {'content-type': 'application/json'},
    );
  }),
  realtimeSessionId: () => null,
);

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('uk'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  group('ApiRepeatRepository', () {
    test('should start the next game with the date and name', () async {
      final sent = <http.Request>[];
      final repository = ApiRepeatRepository(
        _api({
          'group': {'id': 'g2', 'name': 'Spring'},
          'inviteUrl': 'https://api.test/j/t',
        }, sent),
        _Store(),
      );

      final created = await repository.repeat(
        'g1',
        startDate: DateTime(2027, 3, 1),
        name: 'Spring',
      );

      expect(sent.single.url.path, '/groups/g1/repeat');
      expect(jsonDecode(sent.single.body), {
        'startDate': '2027-03-01',
        'name': 'Spring',
      });
      expect(created.groupId, 'g2');
    });

    test('should sign the device into the next game after one tap', () async {
      final sent = <http.Request>[];
      final store = _Store();
      final repository = ApiRepeatRepository(
        _api(
          {
            'accessToken': 'a',
            'refreshToken': 'r',
            'expiresAt': 1,
            'member': {
              'id': 'm2',
              'groupId': 'g2',
              'displayName': 'Ira',
              'status': 'active',
            },
          },
          sent,
          store: store,
        ),
        store,
      );

      final member = await repository.joinNextGame(
        'g1',
        consentVersion: '2026-12',
      );

      expect(sent.single.url.path, '/groups/g1/next-game/join');
      expect(jsonDecode(sent.single.body), {
        'consent': {'version': '2026-12'},
      });
      expect(member.groupId, 'g2');
      expect(store.written?.groupId, 'g2');
    });
  });

  group('GroupSummary', () {
    test('should read the next game a finished group points to', () async {
      final summary = await ApiGroupsRepository(
        _api({
          'id': 'g1',
          'name': 'Office',
          'ownerUid': 'o1',
          'status': 'finished',
          'nextGame': {'groupId': 'g2', 'name': 'Spring'},
        }, []),
      ).group('g1');

      expect(summary.nextGameName, 'Spring');
    });
  });

  group('RepeatGameCard', () {
    testWidgets('should start tomorrow under the same name by default', (
      tester,
    ) async {
      (String, DateTime)? started;
      await tester.pumpWidget(
        _app(
          RepeatGameCard(
            groupName: 'Office',
            today: DateTime(2026, 12, 20),
            onStart: (name, start) async => started = (name, start),
          ),
        ),
      );

      await tester.tap(find.text('Нова гра з цією командою'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Office'), findsOneWidget);
      await tester.tap(find.text('Створити гру'));
      await tester.pumpAndSettle();

      expect(started, ('Office', DateTime(2026, 12, 21)));
    });

    testWidgets('should not start without a name and say why it failed', (
      tester,
    ) async {
      var calls = 0;
      await tester.pumpWidget(
        _app(
          RepeatGameCard(
            groupName: 'Office',
            today: DateTime(2026, 12, 20),
            onStart: (name, start) async {
              calls++;
              throw Exception('offline');
            },
          ),
        ),
      );
      await tester.tap(find.text('Нова гра з цією командою'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '  ');
      await tester.tap(find.text('Створити гру'));
      await tester.pump();
      expect(calls, 0);

      await tester.enterText(find.byType(TextField), 'Spring');
      await tester.tap(find.text('Створити гру'));
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(find.text('Щось пішло не так. Спробуй ще раз.'), findsOneWidget);
    });
  });

  group('NextGameNotice', () {
    testWidgets('should join only after the player agrees to the terms', (
      tester,
    ) async {
      var joins = 0;
      await tester.pumpWidget(
        _app(NextGameNotice(name: 'Spring', onJoin: () async => joins++)),
      );
      expect(find.textContaining('Spring'), findsWidgets);

      await tester.tap(find.text('Приєднатися'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Фото й бали'), findsOneWidget);
      expect(joins, 0);
      await tester.tap(find.text('Скасувати'));
      await tester.pumpAndSettle();
      expect(joins, 0);

      await tester.tap(find.text('Приєднатися'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Приєднатися').last);
      await tester.pumpAndSettle();
      expect(joins, 1);
    });
  });
}
