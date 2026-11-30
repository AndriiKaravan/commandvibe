import 'package:commandvibe/core/update/http_build_probe.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('HttpBuildProbe', () {
    final base = Uri.parse('https://game.test/play/');

    test('should read the ETag of the script, past any cache', () async {
      late http.BaseRequest seen;
      final probe = HttpBuildProbe(
        MockClient((request) async {
          seen = request;
          return http.Response('', 200, headers: {'etag': '"abc"'});
        }),
        base,
        now: () => DateTime.fromMillisecondsSinceEpoch(42),
      );

      expect(await probe.fingerprint(), '"abc"');
      expect(seen.method, 'HEAD');
      expect(seen.url.toString(), 'https://game.test/play/main.dart.js?v=42');
    });

    test('should know nothing when the server answers with an error', () async {
      final probe = HttpBuildProbe(
        MockClient((_) async => http.Response('', 503)),
        base,
      );

      expect(await probe.fingerprint(), isNull);
    });

    test('should know nothing when the network is gone', () async {
      final probe = HttpBuildProbe(
        MockClient((_) async => throw http.ClientException('offline')),
        base,
      );

      expect(await probe.fingerprint(), isNull);
    });
  });
}
