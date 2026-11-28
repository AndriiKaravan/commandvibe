import 'dart:convert';

import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/core/platform/session_store.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _Store implements SessionStore {
  @override
  Future<StoredSession?> read() async => null;

  @override
  Future<void> write(StoredSession value) async {}

  @override
  Future<void> clear() async {}
}

ApiGroupsRepository _repositoryAnswering(Map<String, dynamic> body) =>
    ApiGroupsRepository(
      ApiClient(
        baseUri: Uri.parse('https://api.test'),
        sessionStore: _Store(),
        client: MockClient(
          (request) async => http.Response(
            jsonEncode(body),
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
        realtimeSessionId: () => null,
      ),
    );

void main() {
  group('ApiGroupsRepository', () {
    test('should read the announced erase date of a finished game', () async {
      final summary = await _repositoryAnswering({
        'id': 'g1',
        'name': 'Office',
        'ownerUid': 'o1',
        'autoEraseAt': '2027-01-07T08:00:00.000Z',
        'status': 'draft',
      }).group('g1');

      expect(summary.isDraft, isTrue);

      expect(summary.autoEraseAt, DateTime.utc(2027, 1, 7, 8));
      expect(summary.deletionAt, isNull);
    });

    test('should read when the bot lost the group chat', () async {
      final summary = await _repositoryAnswering({
        'id': 'g1',
        'name': 'Office',
        'ownerUid': 'o1',
        'telegramLostAt': '2026-12-03T10:00:00.000Z',
        'status': 'active',
      }).group('g1');

      expect(summary.telegramLostAt, DateTime.utc(2026, 12, 3, 10));
      expect(summary.isDraft, isFalse);
    });

    test('should have no erase date before the first warning', () async {
      final summary = await _repositoryAnswering({
        'id': 'g1',
        'name': 'Office',
        'ownerUid': 'o1',
      }).group('g1');

      expect(summary.autoEraseAt, isNull);
    });
  });
}
