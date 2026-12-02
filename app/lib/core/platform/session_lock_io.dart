import 'package:commandvibe/core/platform/session_lock.dart';

class DirectSessionLock implements SessionLock {
  const DirectSessionLock();

  @override
  Future<T> run<T>(Future<T> Function() body) => body();
}

SessionLock createPlatformSessionLock() => const DirectSessionLock();
