import 'package:commandvibe/core/app_config.dart';
import 'package:commandvibe/core/platform/link_opener.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/features/groups/ui/telegram_link_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Organizer-only: the steps to link the group's Telegram chat, and the code for the last one.
class TelegramLinkCard extends StatefulWidget {
  const TelegramLinkCard({super.key, required this.groupId, this.opener});

  final String groupId;

  /// Opens the bot's page; the app's own opener unless a test supplies one.
  final LinkOpener? opener;

  @override
  State<TelegramLinkCard> createState() => _TelegramLinkCardState();
}

class _TelegramLinkCardState extends State<TelegramLinkCard> {
  TelegramLinkViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _viewModel ??= TelegramLinkViewModel(
      ServicesScope.of(context).telegramLink,
      groupId: widget.groupId,
    );
  }

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: _viewModel!,
      builder: (context, _) {
        final viewModel = _viewModel!;
        final code = viewModel.code;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(l10n.telegramConnectTitle, style: text.titleMedium),
            Text(l10n.telegramStepAdd('@${AppConfig.telegramBot}')),
            OutlinedButton.icon(
              key: const Key('telegram-open-bot'),
              onPressed: () =>
                  (widget.opener ?? ServicesScope.of(context).links).open(
                    AppConfig.telegramBotUri,
                  ),
              icon: const Icon(Icons.open_in_new),
              label: Text(l10n.telegramOpenBot('@${AppConfig.telegramBot}')),
            ),
            Text(l10n.telegramStepSend),
            if (viewModel.status == TelegramLinkStatus.failed)
              Text(l10n.telegramConnectFailed),
            if (viewModel.status == TelegramLinkStatus.unavailable)
              Text(l10n.telegramConnectUnavailable),
            if (code != null) ...[
              SelectableText(
                code.command,
                key: const Key('telegram-command'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(l10n.telegramConnectExpires),
              OutlinedButton.icon(
                key: const Key('telegram-copy'),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: code.command));
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(l10n.copied)));
                  }
                },
                icon: const Icon(Icons.copy),
                label: Text(l10n.telegramCopyCommand),
              ),
            ],
            OutlinedButton(
              key: const Key('telegram-code'),
              onPressed: viewModel.status == TelegramLinkStatus.busy
                  ? null
                  : viewModel.request,
              child: Text(l10n.telegramConnectButton),
            ),
            Text(l10n.telegramStepDone),
          ],
        );
      },
    );
  }
}
