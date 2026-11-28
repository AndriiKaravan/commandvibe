import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:ks_core/ks_core.dart';

/// Whether this build attests itself with App Check: Android and iOS only.
/// The web needs a reCAPTCHA Enterprise site key first; without one its
/// token calls would only add delay, so web requests go out plain.
const bool appCheckEnabled = !kIsWeb;

/// The HTTP client the API client talks through.
///
/// With [attest] the App Check providers are installed in the background and
/// every request carries `X-Firebase-AppCheck` when a token is ready in time;
/// start-up never waits for it and a missing token never stops a request.
http.Client apiHttpClient({
  bool attest = appCheckEnabled,
  AppIntegrity? integrity,
  http.Client? inner,
}) {
  if (!attest) {
    return inner ?? http.Client();
  }
  final checks = integrity ?? AppIntegrity();
  unawaited(checks.activate());
  return AppIntegrityClient(integrity: checks, inner: inner);
}
