import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/features/groups/ui/group_deletion_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// A local date and time, e.g. for the deletion and erase notices.
String noticeTime(BuildContext context, DateTime at) {
  final local = at.toLocal();
  final material = MaterialLocalizations.of(context);
  return '${material.formatMediumDate(local)}, '
      '${material.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
}

/// Tells everyone in the group that it is going away; the organizer can take it back.
class GroupDeletionBanner extends StatefulWidget {
  const GroupDeletionBanner({
    super.key,
    required this.groupId,
    required this.deletionAt,
    required this.isOwner,
    required this.onChanged,
  });

  final String groupId;
  final DateTime deletionAt;
  final bool isOwner;
  final Future<void> Function() onChanged;

  @override
  State<GroupDeletionBanner> createState() => _GroupDeletionBannerState();
}

class _GroupDeletionBannerState extends State<GroupDeletionBanner> {
  GroupDeletionViewModel? _model;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _model ??= GroupDeletionViewModel(
      ServicesScope.of(context).retention,
      groupId: widget.groupId,
      onChanged: widget.onChanged,
    );
  }

  @override
  void dispose() {
    _model?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: _model!,
      builder: (context, _) => Container(
        key: const Key('group-deletion-banner'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(
              l10n.groupDeletionBanner(noticeTime(context, widget.deletionAt)),
              style: TextStyle(
                color: scheme.onErrorContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (_model!.failed) Text(l10n.groupDeletionFailed),
            if (widget.isOwner)
              OutlinedButton(
                key: const Key('cancel-group-deletion'),
                onPressed: _model!.busy ? null : _model!.cancel,
                child: Text(l10n.groupDeletionCancel),
              ),
          ],
        ),
      ),
    );
  }
}

/// Organizer: asks to delete the group after a confirmation that names the 24 hours.
class DeleteGroupButton extends StatefulWidget {
  const DeleteGroupButton({
    super.key,
    required this.groupId,
    required this.onChanged,
  });

  final String groupId;
  final Future<void> Function() onChanged;

  @override
  State<DeleteGroupButton> createState() => _DeleteGroupButtonState();
}

class _DeleteGroupButtonState extends State<DeleteGroupButton> {
  GroupDeletionViewModel? _model;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _model ??= GroupDeletionViewModel(
      ServicesScope.of(context).retention,
      groupId: widget.groupId,
      onChanged: widget.onChanged,
    );
  }

  @override
  void dispose() {
    _model?.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final l10n = AppLocalizations.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.groupDeleteTitle),
        content: Text(l10n.groupDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('confirm-delete-group'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.groupDeleteConfirm),
          ),
        ],
      ),
    );
    if (sure == true) {
      await _model!.request();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: _model!,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            key: const Key('delete-group'),
            onPressed: _model!.busy ? null : _ask,
            icon: const Icon(Icons.delete_forever_outlined),
            label: Text(l10n.groupDeleteButton),
          ),
          if (_model!.failed) Text(l10n.groupDeletionFailed),
        ],
      ),
    );
  }
}
