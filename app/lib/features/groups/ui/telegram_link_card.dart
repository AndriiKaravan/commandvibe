import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/features/groups/ui/telegram_link_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Organizer-only: gets the code that links the group's Telegram chat.
class TelegramLinkCard extends StatefulWidget {
  const TelegramLinkCard({super.key, required this.groupId});

  final String groupId;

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
            Text(l10n.telegramConnectBody),
            if (viewModel.status == TelegramLinkStatus.failed)
              Text(l10n.telegramConnectFailed),
            if (viewModel.status == TelegramLinkStatus.unavailable)
              Text(l10n.telegramConnectUnavailable),
            if (code != null) ...[
              Text(l10n.telegramConnectCommand(code.command)),
              SelectableText(
                code.command,
                key: const Key('telegram-command'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(l10n.telegramConnectExpires),
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: code.command));
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(l10n.copied)));
                  }
                },
                icon: const Icon(Icons.copy),
                label: Text(l10n.copyInvite),
              ),
            ],
            OutlinedButton(
              key: const Key('telegram-code'),
              onPressed: viewModel.status == TelegramLinkStatus.busy
                  ? null
                  : viewModel.request,
              child: Text(l10n.telegramConnectButton),
            ),
          ],
        );
      },
    );
  }
}
