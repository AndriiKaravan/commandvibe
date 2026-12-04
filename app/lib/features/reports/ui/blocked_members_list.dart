import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/adaptive_sheet.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

typedef BlockedMember = ({String id, String name});

/// Opens the list of members this player blocked in [groupId], with a way to undo each.
Future<void> showBlockedMembers(BuildContext context, String groupId) {
  final services = ServicesScope.of(context);
  return showAdaptiveSheet<void>(
    context,
    builder: (context) => SafeArea(
      child: BlockedMembersList(
        load: () async {
          final ids = await services.blocks.blockedIn(groupId);
          final members = await services.groups.members(groupId);
          return [
            for (final member in members)
              if (ids.contains(member.id))
                (id: member.id, name: member.displayName),
          ];
        },
        unblock: (id) => services.blocks.unblock(groupId, id),
      ),
    ),
  );
}

/// The members this player blocked; [unblock] lets their photos and comments back in.
class BlockedMembersList extends StatefulWidget {
  const BlockedMembersList({
    super.key,
    required this.load,
    required this.unblock,
  });

  final Future<List<BlockedMember>> Function() load;
  final Future<void> Function(String memberId) unblock;

  @override
  State<BlockedMembersList> createState() => _BlockedMembersListState();
}

class _BlockedMembersListState extends State<BlockedMembersList> {
  List<BlockedMember>? _members;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    try {
      final members = await widget.load();
      if (mounted) {
        setState(() {
          _members = members;
          _failed = false;
        });
      }
    } on ApiException {
      _fail();
    } on NetworkException {
      _fail();
    }
  }

  void _fail() {
    if (mounted) {
      setState(() => _failed = true);
    }
  }

  Future<void> _unblock(String id) async {
    try {
      await widget.unblock(id);
    } on ApiException {
      // Reloaded below: the list shows what the server kept.
    } on NetworkException {
      // Same.
    }
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final members = _members;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          title: Text(
            l10n.blockedTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (members == null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: _failed
                  ? Text(l10n.networkError)
                  : const CircularProgressIndicator(),
            ),
          )
        else if (members.isEmpty)
          ListTile(title: Text(l10n.blockedEmpty))
        else
          for (final member in members)
            ListTile(
              title: Text(member.name),
              trailing: TextButton(
                key: Key('unblock-${member.id}'),
                onPressed: () => _unblock(member.id),
                child: Text(l10n.unblock),
              ),
            ),
      ],
    );
  }
}
