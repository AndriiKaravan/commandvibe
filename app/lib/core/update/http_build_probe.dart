import 'package:commandvibe/core/update/build_watch.dart';
import 'package:http/http.dart' as http;

/// The `ETag` of the page's own script: the server changes it whenever a new build is deployed.
///
/// The query keeps any cache between the browser and the server out of the answer.
class HttpBuildProbe implements BuildProbe {
  HttpBuildProbe(this._client, this._base, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final http.Client _client;
  final Uri _base;
  final DateTime Function() _now;

  @override
  Future<String?> fingerprint() async {
    try {
      final response = await _client.head(
        _base.resolve('main.dart.js?v=${_now().millisecondsSinceEpoch}'),
      );
      return response.statusCode == 200 ? response.headers['etag'] : null;
    } on Object {
      // Offline or blocked: no answer is not a new build.
      return null;
    }
  }
}
