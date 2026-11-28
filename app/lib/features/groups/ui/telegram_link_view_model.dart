import 'package:commandvibe/features/groups/data/telegram_link_repository.dart';
import 'package:flutter/foundation.dart';

enum TelegramLinkStatus { idle, busy, ready, failed, unavailable }

/// Asks for a code on request; a code is single-use, so it is never fetched by itself.
class TelegramLinkViewModel extends ChangeNotifier {
  TelegramLinkViewModel(this._repository, {required this.groupId});

  final TelegramLinkRepository _repository;
  final String groupId;

  TelegramLinkStatus _status = TelegramLinkStatus.idle;
  TelegramLinkCode? _code;
  bool _disposed = false;

  TelegramLinkStatus get status => _status;
  TelegramLinkCode? get code => _code;

  Future<void> request() async {
    if (_status == TelegramLinkStatus.busy) {
      return;
    }
    _set(TelegramLinkStatus.busy);
    try {
      _code = await _repository.issueCode(groupId);
      _set(TelegramLinkStatus.ready);
    } on TelegramUnavailableException {
      _set(TelegramLinkStatus.unavailable);
    } on Exception {
      _set(TelegramLinkStatus.failed);
    }
  }

  void _set(TelegramLinkStatus status) {
    _status = status;
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
