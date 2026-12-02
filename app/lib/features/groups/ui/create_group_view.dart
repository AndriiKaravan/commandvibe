import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'dart:async';

import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/core/platform/session_store.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/confirm_dialog.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/features/groups/ui/create_group_view_model.dart';
import 'package:commandvibe/features/groups/ui/invite_qr_card.dart';
import 'package:commandvibe/features/groups/ui/organizer_exit.dart';
import 'package:commandvibe/features/groups/ui/telegram_link_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

Future<String> _deviceTimeZone() async =>
    (await FlutterTimezone.getLocalTimezone()).identifier;

class CreateGroupView extends StatefulWidget {
  const CreateGroupView({super.key});

  @override
  State<CreateGroupView> createState() => _CreateGroupViewState();
}

class _CreateGroupViewState extends State<CreateGroupView> {
  final _name = TextEditingController();
  CreateGroupViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final services = ServicesScope.of(context);
    _viewModel ??= CreateGroupViewModel(
      services.groups,
      timezone: _deviceTimeZone,
      enableSanta: (groupId) {
        final now = DateTime.now();
        // A week to sign up; the organizer moves the date on the Santa screen.
        return services.santa.configure(
          groupId,
          drawAt: DateTime(now.year, now.month, now.day + 7, 10),
        );
      },
    )..addListener(_onChange);
  }

  bool _loggedCreation = false;

  Future<void> _onChange() async {
    final created = _viewModel!.created;
    if (created == null || _loggedCreation) {
      return;
    }
    _loggedCreation = true;
    unawaited(
      ServicesScope.of(context).analytics.log(AnalyticsEvent.groupCreated),
    );
    // The organizer's session remembers the last group so the app reopens it.
    final sessions = ServicesScope.of(context).sessions;
    final session = await sessions.read();
    if (session != null) {
      await sessions.write(
        StoredSession(
          accessToken: session.accessToken,
          refreshToken: session.refreshToken,
          expiresAt: session.expiresAt,
          kind: session.kind,
          groupId: created.groupId,
        ),
      );
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: _viewModel!,
      builder: (context, _) {
        final created = _viewModel!.created;
        if (created != null) {
          return ShareInvite(
            inviteUrl: created.inviteUrl,
            groupId: created.groupId,
            groupName: _name.text.trim(),
          );
        }
        final createButton = FilledButton(
          onPressed: _viewModel!.isBusy
              ? null
              : () => _viewModel!.create(
                  _name.text,
                  language: Localizations.localeOf(context).languageCode,
                ),
          child: Text(l10n.createGroupAction),
        );
        // While the keyboard is up the button is pinned above it, so it is never scrolled out of sight.
        final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
        return GlassPage(
          title: l10n.createGroupTitle,
          footer: typing ? createButton : null,
          children: [
            TextField(
              controller: _name,
              key: const Key('group-name'),
              maxLength: maxGroupNameLength,
              decoration: InputDecoration(
                labelText: l10n.groupNameLabel,
                errorText: switch (_viewModel!.nameProblem) {
                  final problem? => fieldProblemText(
                    l10n,
                    problem,
                    max: maxGroupNameLength,
                  ),
                  null => null,
                },
              ),
            ),
            SwitchListTile(
              value: _viewModel!.playsToo,
              onChanged: _viewModel!.setPlaysToo,
              title: Text(l10n.playsTooLabel),
            ),
            SwitchListTile(
              value: _viewModel!.approveNew,
              onChanged: _viewModel!.setApproveNew,
              title: Text(l10n.approveNewLabel),
            ),
            SwitchListTile(
              key: const Key('create-santa'),
              value: _viewModel!.santa,
              onChanged: _viewModel!.setSanta,
              title: Text(l10n.santaCreateSwitch),
              subtitle: Text(l10n.santaCreateHint),
            ),
            if (_viewModel!.error == CreateGroupError.invalidName &&
                _viewModel!.nameProblem == null)
              FormMessage(l10n.invalidName),
            if (_viewModel!.error == CreateGroupError.failed)
              FormMessage(l10n.genericError),
            if (!typing) createButton,
            const OrganizerExit(),
          ],
        );
      },
    );
  }
}

/// The link of a group with share and copy actions.
class ShareInvite extends StatelessWidget {
  const ShareInvite({
    super.key,
    required this.inviteUrl,
    required this.groupId,
    this.groupName,
    this.onReset,
  });

  final String inviteUrl;
  final String groupId;
  final String? groupName;

  /// Makes a new link, after the person confirms that the old one and its printed codes stop working.
  final Future<void> Function()? onReset;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GlassPage(
      title: l10n.inviteTitle,
      children: [
        Text(l10n.inviteBody),
        SelectableText(
          inviteUrl,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        FilledButton.icon(
          onPressed: () {
            ServicesScope.of(
              context,
            ).analytics.log(AnalyticsEvent.inviteShared);
            SharePlus.instance.share(ShareParams(uri: Uri.parse(inviteUrl)));
          },
          icon: const Icon(Icons.ios_share),
          label: Text(l10n.shareInvite),
        ),
        OutlinedButton.icon(
          onPressed: () async {
            ServicesScope.of(
              context,
            ).analytics.log(AnalyticsEvent.inviteShared);
            await Clipboard.setData(ClipboardData(text: inviteUrl));
            if (context.mounted) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(l10n.copied)));
            }
          },
          icon: const Icon(Icons.copy),
          label: Text(l10n.copyInvite),
        ),
        InviteQrCard(inviteUrl: inviteUrl, groupName: groupName),
        if (onReset != null)
          TextButton(
            key: const Key('invite-reset'),
            onPressed: () async {
              if (await confirmDestructive(
                context,
                title: l10n.inviteResetTitle,
                body: l10n.inviteRotateWarning,
                confirmLabel: l10n.inviteRotateButton,
              )) {
                await onReset!();
              }
            },
            child: Text(l10n.inviteRotateButton),
          ),
        const Divider(),
        TelegramLinkCard(groupId: groupId),
        TextButton(
          onPressed: () => context.go('/g/$groupId'),
          child: Text(l10n.toGroup),
        ),
      ],
    );
  }
}
