import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/features/groups/ui/delete_account_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Organizer: erases the account and all their groups after listing what will disappear.
class DeleteAccountButton extends StatelessWidget {
  const DeleteAccountButton({super.key});

  Future<void> _ask(BuildContext context) async {
    final services = ServicesScope.of(context);
    final l10n = AppLocalizations.of(context);
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final model = DeleteAccountViewModel(
      services.groups,
      services.retention,
      endSession: () async {
        try {
          await services.organizerSignIn.signOut();
        } on Object {
          // The server account is gone; a stale local sign-in is harmless.
        }
        await services.sessions.clear();
        services.realtime.authChanged();
        router.go('/');
      },
    );
    await model.load();
    if (!context.mounted || !model.listed) {
      if (!model.listed) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.accountDeleteListFailed)),
        );
      }
      model.dispose();
      return;
    }
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.accountDeleteTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(l10n.accountDeleteBody),
            Text(
              model.groups.isEmpty
                  ? l10n.accountDeleteNoGroups
                  : l10n.accountDeleteGroups,
            ),
            for (final group in model.groups)
              Text('• ${group.name}', key: Key('account-group-${group.id}')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('confirm-delete-account'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.accountDeleteConfirm),
          ),
        ],
      ),
    );
    if (sure == true && !await model.delete()) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.accountDeleteFailed)));
    }
    model.dispose();
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: const Key('delete-account'),
    onPressed: () => _ask(context),
    icon: const Icon(Icons.person_off_outlined),
    label: Text(AppLocalizations.of(context).accountDeleteButton),
  );
}
