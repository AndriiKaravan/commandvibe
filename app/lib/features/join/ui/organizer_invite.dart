import 'package:commandvibe/core/ui/confirm_dialog.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// An invite opened on a device where an organizer is signed in: stay with one's own groups, or sign
/// out and join this one as a player.
class OrganizerInviteBody extends StatelessWidget {
  const OrganizerInviteBody({
    super.key,
    required this.groupName,
    required this.ownsGroup,
    required this.onOpenGroups,
    required this.onJoinAsPlayer,
  });

  final String groupName;

  /// The link is of the organizer's own group.
  final bool ownsGroup;
  final VoidCallback onOpenGroups;
  final Future<void> Function() onJoinAsPlayer;

  Future<void> _askAndJoin(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final sure = await confirmDestructive(
      context,
      title: l10n.signOutOrganizerTitle,
      body: l10n.signOutOrganizerBody,
      confirmLabel: l10n.signOut,
    );
    if (sure) {
      await onJoinAsPlayer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GlassPage(
      children: [
        Text(
          l10n.joinTitle(groupName),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        FormMessage(l10n.organizerOwnLink, isError: false),
        FilledButton(
          key: const Key('organizer-to-groups'),
          onPressed: onOpenGroups,
          child: Text(ownsGroup ? l10n.toGroup : l10n.toMyGroups),
        ),
        OutlinedButton(
          key: const Key('organizer-join-as-player'),
          onPressed: () => _askAndJoin(context),
          child: Text(l10n.signOutAndJoin),
        ),
      ],
    );
  }
}
