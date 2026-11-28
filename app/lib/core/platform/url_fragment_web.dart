import 'package:web/web.dart' as web;

/// Drops the `#...` part of the address without a reload or a new history entry.
void clearUrlFragment() {
  final location = web.window.location;
  web.window.history.replaceState(
    null,
    '',
    '${location.pathname}${location.search}',
  );
}
