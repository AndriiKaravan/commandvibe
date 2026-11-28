import 'package:commandvibe/core/api/api_http_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ks_core/ks_core.dart';

class _Tokens implements AppCheckTokenSource {
  int activations = 0;

  @override
  Future<void> activate() async => activations++;

  @override
  Future<String?> getToken({bool forceRefresh = false}) async => 'attested';
}

void main() {
  group('apiHttpClient', () {
    late Map<String, String> sent;
    final inner = MockClient((request) async {
      sent = request.headers;
      return http.Response('{}', 200);
    });

    test('should attest every API request on Android and iOS', () async {
      final tokens = _Tokens();

      final client = apiHttpClient(
        attest: true,
        integrity: AppIntegrity(source: tokens),
        inner: inner,
      );
      await client.get(Uri.parse('https://api.test/me'));

      expect(tokens.activations, 1);
      expect(sent[AppIntegrity.headerName], 'attested');
    });

    test(
      'should send requests without App Check where it is not set up',
      () async {
        final tokens = _Tokens();

        final client = apiHttpClient(
          attest: false,
          integrity: AppIntegrity(source: tokens),
          inner: inner,
        );
        await client.get(Uri.parse('https://api.test/me'));

        expect(tokens.activations, 0);
        expect(sent.containsKey(AppIntegrity.headerName), isFalse);
      },
    );
  });
}
