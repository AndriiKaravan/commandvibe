import 'dart:async';

import 'package:commandvibe/core/platform/link_opener.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/design/app_card.dart';
import 'package:commandvibe/features/profile/notification_settings_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Push permission and the two switches for what a member wants to hear about.
class NotificationSettingsCard extends StatelessWidget {
  const NotificationSettingsCard({super.key, required this.model, this.opener});

  final NotificationSettingsViewModel model;

  /// Opens the bot; the app's own by default.
  final LinkOpener? opener;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: model,
      builder: (context, _) => AppCard(
        title: l10n.notifSettingsTitle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            _PushRow(model: model, l10n: l10n),
            if (model.playing) ...[
              SwitchListTile(
                key: const Key('notify-tasks'),
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.notifSettingsTasks),
                value: model.tasks,
                onChanged: model.setTasks,
              ),
              SwitchListTile(
                key: const Key('notify-social'),
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.notifSettingsSocial),
                value: model.social,
                onChanged: model.setSocial,
              ),
              _TelegramRow(model: model, opener: opener),
              Text(
                l10n.notifQuietHours,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (model.failed)
              Text(
                l10n.notifSettingsFailed,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    );
  }
}

class _PushRow extends StatelessWidget {
  const _PushRow({required this.model, required this.l10n});

  final NotificationSettingsViewModel model;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) => switch (model.pushState) {
    PushState.unknown => const SizedBox.shrink(),
    PushState.on => Text(l10n.notifPushOn),
    PushState.off => Row(
      children: [
        Expanded(child: Text(l10n.notifPushOff)),
        FilledButton(
          key: const Key('enable-push'),
          onPressed: model.enablePush,
          child: Text(l10n.notifPushEnable),
        ),
      ],
    ),
    PushState.denied => Text(l10n.notifPushDenied),
    PushState.unsupported => Text(l10n.notifPushUnsupported),
    PushState.needsHomeScreen => Text(l10n.notifPushHomeScreen),
    PushState.notConfigured => Text(l10n.notifPushNotConfigured),
  };
}

/// Personal news in Telegram, by the person's choice; the bot writes only after they press Start.
class _TelegramRow extends StatelessWidget {
  const _TelegramRow({required this.model, this.opener});

  final NotificationSettingsViewModel model;
  final LinkOpener? opener;

  Future<void> _connect(BuildContext context) async {
    final links = opener ?? ServicesScope.of(context).links;
    var opened = false;
    try {
      opened = await links.open(await model.telegramLink());
    } on Exception {
      opened = false;
    }
    if (opened) {
      unawaited(model.watchTelegramLink());
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).genericError)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (model.telegramLinked) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.send),
        title: Text(l10n.notifTelegramOn),
        trailing: TextButton(
          key: const Key('telegram-dm-off'),
          onPressed: model.unlinkTelegram,
          child: Text(l10n.notifTelegramOff),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        OutlinedButton.icon(
          key: const Key('telegram-dm-on'),
          onPressed: () => _connect(context),
          icon: const Icon(Icons.send),
          label: Text(l10n.notifTelegramConnect),
        ),
        Text(
          l10n.notifTelegramHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
