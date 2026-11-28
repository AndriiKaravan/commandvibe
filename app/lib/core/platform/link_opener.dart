import 'package:url_launcher/url_launcher.dart';

/// Opens a web page outside the app (policy pages).
abstract interface class LinkOpener {
  Future<void> open(Uri uri);
}

class UrlLauncherOpener implements LinkOpener {
  const UrlLauncherOpener();

  @override
  Future<void> open(Uri uri) async {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
