import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/features/groups/ui/group_deletion_widgets.dart';
import 'package:commandvibe/features/groups/ui/telegram_link_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The group's deletion request or the erase date of its finished game, on every tab, live.
class GroupNotices extends StatelessWidget {
  const GroupNotices({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<GroupLiveScope>();
    if (scope == null) {
      return const SizedBox.shrink();
    }
    final live = scope.live;
    return ListenableBuilder(
      listenable: live.group,
      builder: (context, _) {
        final summary = live.group.value;
        if (summary?.deletionAt case final deletionAt?) {
          return _Spaced(
            GroupDeletionBanner(
              groupId: live.groupId,
              deletionAt: deletionAt,
              isOwner: live.isOwner,
              onChanged: live.group.reload,
            ),
          );
        }
        return Column(
          children: [
            if (summary?.autoEraseAt case final eraseAt?)
              _Spaced(
                _EraseNotice(eraseAt: eraseAt, isDraft: summary!.isDraft),
              ),
            if (live.isOwner && summary?.telegramLostAt != null)
              _Spaced(_TelegramLostNotice(groupId: live.groupId)),
          ],
        );
      },
    );
  }
}

class _Spaced extends StatelessWidget {
  const _Spaced(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(bottom: 16), child: child);
}

class _EraseNotice extends StatelessWidget {
  const _EraseNotice({required this.eraseAt, required this.isDraft});

  final DateTime eraseAt;
  final bool isDraft;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const Key('group-erase-notice'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        spacing: 12,
        children: [
          Icon(Icons.schedule, color: scheme.onTertiaryContainer),
          Expanded(
            child: Text(
              isDraft
                  ? l10n.groupEraseNoticeDraft(noticeTime(context, eraseAt))
                  : l10n.groupEraseNotice(noticeTime(context, eraseAt)),
              style: TextStyle(color: scheme.onTertiaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

/// Organizer: the bot was removed from the chat or the chat is gone, so news stopped going there.
class _TelegramLostNotice extends StatefulWidget {
  const _TelegramLostNotice({required this.groupId});

  final String groupId;

  @override
  State<_TelegramLostNotice> createState() => _TelegramLostNoticeState();
}

class _TelegramLostNoticeState extends State<_TelegramLostNotice> {
  bool _relinking = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const Key('telegram-lost-notice'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            l10n.telegramLostTitle,
            style: TextStyle(
              color: scheme.onSecondaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            l10n.telegramLostBody,
            style: TextStyle(color: scheme.onSecondaryContainer),
          ),
          if (_relinking)
            TelegramLinkCard(groupId: widget.groupId)
          else
            OutlinedButton(
              key: const Key('telegram-relink'),
              onPressed: () => setState(() => _relinking = true),
              child: Text(l10n.telegramLostRelink),
            ),
        ],
      ),
    );
  }
}
