import 'dart:js_interop';

import 'package:commandvibe/core/platform/session_lock.dart';
import 'package:web/web.dart' as web;

const _name = 'cv-session-refresh';

/// The Web Locks API: tabs of one origin wait for each other.
class WebSessionLock implements SessionLock {
  const WebSessionLock();

  @override
  Future<T> run<T>(Future<T> Function() body) async {
    late T result;
    (Object, StackTrace)? failure;
    Future<void> guarded() async {
      try {
        result = await body();
      } catch (error, stack) {
        failure = (error, stack);
      }
    }

    await web.window.navigator.locks
        .request(_name, ((web.Lock? lock) => guarded().toJS).toJS)
        .toDart;
    if (failure case (final error, final stack)) {
      Error.throwWithStackTrace(error, stack);
    }
    return result;
  }
}

SessionLock createPlatformSessionLock() => const WebSessionLock();
