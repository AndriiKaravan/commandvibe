import 'dart:async';

import 'package:commandvibe/core/app_config.dart';
import 'package:http/http.dart' as http;
import 'package:ks_core/ks_core.dart';

/// App Check for this build: Play Integrity, App Attest, or reCAPTCHA Enterprise on the web.
FirebaseAppCheckTokenSource appCheckTokenSource() =>
    FirebaseAppCheckTokenSource(
      webRecaptchaSiteKey: AppConfig.recaptchaSiteKey,
    );

/// The HTTP client the API client talks through.
///
/// Every request names its platform (`X-App-Platform`), so the server's App Check log tells web from apps.
/// With [attest] the App Check providers are installed in the background and every request carries
/// `X-Firebase-AppCheck` when a token is ready in time; start-up never waits for it and a missing token
/// never stops a request.
http.Client apiHttpClient({
  bool attest = true,
  AppIntegrity? integrity,
  http.Client? inner,
}) {
  final base = _PlatformHeader(inner ?? http.Client());
  if (!attest) {
    return base;
  }
  final checks = integrity ?? AppIntegrity(source: appCheckTokenSource());
  unawaited(checks.activate());
  return AppIntegrityClient(integrity: checks, inner: base);
}

class _PlatformHeader extends http.BaseClient {
  _PlatformHeader(this._inner);

  final http.Client _inner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers['X-App-Platform'] = ForceUpdate.currentPlatform;
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}
