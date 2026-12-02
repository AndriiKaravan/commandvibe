import 'package:commandvibe/core/platform/session_lock_io.dart'
    if (dart.library.js_interop) 'package:commandvibe/core/platform/session_lock_web.dart';

/// Runs one refresh of the session at a time across everything that shares the stored session: the
/// browser's tabs on the web; an app has a single process, so there it only runs the body.
abstract interface class SessionLock {
  factory SessionLock.platform() => createPlatformSessionLock();

  Future<T> run<T>(Future<T> Function() body);
}
