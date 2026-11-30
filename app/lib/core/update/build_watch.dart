import 'dart:async';

import 'package:flutter/widgets.dart';

/// Tells which build the server hands out right now; null when it cannot be told.
abstract interface class BuildProbe {
  Future<String?> fingerprint();
}

/// Notices that the page was loaded before the latest deploy.
///
/// A tab left open across a deploy keeps running its old code and never asks for the new files, so a
/// person can use an old version for days. The fingerprint is read once at the start and again every
/// [interval] and whenever the person comes back to the tab; a different one means [isStale].
class BuildWatch extends ChangeNotifier with WidgetsBindingObserver {
  BuildWatch(this._probe, {this.interval = const Duration(minutes: 5)});

  final BuildProbe _probe;
  final Duration interval;

  String? _baseline;
  Timer? _timer;
  bool _stale = false;
  bool _disposed = false;

  /// Whether the server has a newer build than the one this page runs.
  bool get isStale => _stale;

  Future<void> start() async {
    WidgetsBinding.instance.addObserver(this);
    _baseline = await _probe.fingerprint();
    _timer = Timer.periodic(interval, (_) => unawaited(check()));
  }

  /// Looks at the server once; an unreachable server says nothing.
  Future<void> check() async {
    final baseline = _baseline;
    if (_stale || baseline == null) {
      return;
    }
    final current = await _probe.fingerprint();
    if (_disposed || current == null || current == baseline) {
      return;
    }
    _stale = true;
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(check());
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
