import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/confirm_dialog.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Ends the organizer's session on this device, Google or Apple included.
Future<void> signOutOrganizer(AppServices services) async {
  try {
    // So the next sign-in asks which account to use.
    await services.organizerSignIn.signOut();
  } on Object {
    // The server session ends below either way.
  }
  await services.push.signOut();
  services.realtime.authChanged();
}

/// The way out for a signed-in organizer: back to the start screen and out of the account, so that
/// someone with no group yet is never stuck on "new group" and can sign in with another account.
class OrganizerExit extends StatelessWidget {
  const OrganizerExit({super.key, this.showBack = true});

  final bool showBack;

  Future<void> _signOut(BuildContext context) async {
    final router = GoRouter.of(context);
    await signOutOrganizer(ServicesScope.of(context));
    router.go('/');
  }

  @override
  Widget build(BuildContext context) => OrganizerExitBody(
    onBack: showBack ? () => context.go('/') : null,
    onSignOut: () => _signOut(context),
  );
}

/// Pure presentation; signing out asks first.
class OrganizerExitBody extends StatelessWidget {
  const OrganizerExitBody({super.key, this.onBack, required this.onSignOut});

  final VoidCallback? onBack;
  final Future<void> Function() onSignOut;

  Future<void> _ask(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final sure = await confirmDestructive(
      context,
      title: l10n.signOutOrganizerTitle,
      body: l10n.signOutOrganizerBody,
      confirmLabel: l10n.signOut,
    );
    if (sure) {
      await onSignOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      children: [
        if (onBack != null)
          TextButton.icon(
            key: const Key('organizer-back'),
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back),
            label: Text(l10n.organizerBack),
          ),
        TextButton.icon(
          key: const Key('organizer-sign-out'),
          onPressed: () => _ask(context),
          icon: const Icon(Icons.logout),
          label: Text(l10n.organizerSignOut),
        ),
      ],
    );
  }
}
