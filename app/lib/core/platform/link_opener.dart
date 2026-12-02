import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a web page outside the app (policy pages, the bot).
abstract interface class LinkOpener {
  /// False when nothing opened, so the caller can tell the person instead of staying silent.
  Future<bool> open(Uri uri);
}

class UrlLauncherOpener implements LinkOpener {
  const UrlLauncherOpener();

  @override
  Future<bool> open(Uri uri) async {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      return true;
    }
    // A browser blocks a new tab opened after a network call (the tap's permission is spent):
    // the same tab still works, and the game comes back with the browser's Back.
    return kIsWeb && await launchUrl(uri, webOnlyWindowName: '_self');
  }
}
