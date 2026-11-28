import 'package:commandvibe/features/groups/data/telegram_link_repository.dart';
import 'package:commandvibe/features/groups/ui/telegram_link_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repository implements TelegramLinkRepository {
  Object? error;
  int calls = 0;

  @override
  Future<TelegramLinkCode> issueCode(String groupId) async {
    calls++;
    if (error != null) throw error!;
    return TelegramLinkCode(
      code: '$groupId-abc',
      expiresAt: DateTime(2026, 12),
    );
  }
}

void main() {
  group('TelegramLinkViewModel', () {
    test('should expose the chat command built from the issued code', () async {
      final repository = _Repository();
      final viewModel = TelegramLinkViewModel(repository, groupId: 'g1');
      await viewModel.request();

      expect(viewModel.status, TelegramLinkStatus.ready);
      expect(viewModel.code?.command, '/connect g1-abc');
    });

    test(
      'should say the bot is unavailable when the server has none',
      () async {
        final repository = _Repository()
          ..error = const TelegramUnavailableException();
        final viewModel = TelegramLinkViewModel(repository, groupId: 'g1');
        await viewModel.request();

        expect(viewModel.status, TelegramLinkStatus.unavailable);
      },
    );

    test('should report a failed request and allow another try', () async {
      final repository = _Repository()..error = Exception('offline');
      final viewModel = TelegramLinkViewModel(repository, groupId: 'g1');
      await viewModel.request();
      expect(viewModel.status, TelegramLinkStatus.failed);

      repository.error = null;
      await viewModel.request();
      expect(viewModel.status, TelegramLinkStatus.ready);
    });
  });
}
