import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/features/account/data/account_linker.dart';
import 'package:commandvibe/features/account/ui/account_link_view_model.dart';
import 'package:commandvibe/features/join/data/join_repository.dart';
import 'package:commandvibe/features/organizer_auth/data/organizer_auth_repository.dart'
    show SignInMethod;
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

String? accountMessageText(
  AppLocalizations l10n,
  AccountLinkMessage? message,
) => switch (message) {
  AccountLinkMessage.taken => l10n.accountTaken,
  AccountLinkMessage.unlinked => l10n.accountUnlinked,
  AccountLinkMessage.failed => l10n.genericError,
  null => null,
};

/// "Sign in from a new device" on the member's own tab; wires the view model to the services.
class AccountLinkCard extends StatefulWidget {
  const AccountLinkCard({super.key, required this.groupId});

  final String groupId;

  @override
  State<AccountLinkCard> createState() => _AccountLinkCardState();
}

class _AccountLinkCardState extends State<AccountLinkCard> {
  AccountLinkViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_viewModel == null) {
      final services = ServicesScope.of(context);
      _viewModel = AccountLinkViewModel(
        services.accountLinker,
        services.memberAccount,
        groupId: widget.groupId,
      )..load();
    }
  }

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AccountLinkCardBody(viewModel: _viewModel!);
}

class AccountLinkCardBody extends StatelessWidget {
  const AccountLinkCardBody({super.key, required this.viewModel});

  final AccountLinkViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final provider = viewModel.provider;
        final message = accountMessageText(l10n, viewModel.message);
        return GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(l10n.accountTitle, style: text.labelLarge),
              if (provider == null) ...[
                Text(l10n.accountHint),
                OutlinedButton.icon(
                  key: const Key('link-google'),
                  onPressed: viewModel.busy
                      ? null
                      : () => viewModel.link(SignInMethod.google),
                  icon: const Icon(Icons.login),
                  label: Text(l10n.accountLinkGoogle),
                ),
                OutlinedButton.icon(
                  key: const Key('link-apple'),
                  onPressed: viewModel.busy
                      ? null
                      : () => viewModel.link(SignInMethod.apple),
                  icon: const Icon(Icons.apple),
                  label: Text(l10n.accountLinkApple),
                ),
              ] else ...[
                Text(
                  provider == AccountProvider.google
                      ? l10n.accountLinkedGoogle
                      : l10n.accountLinkedApple,
                ),
                TextButton(
                  key: const Key('unlink-account'),
                  onPressed: viewModel.busy ? null : viewModel.unlink,
                  child: Text(l10n.accountUnlink),
                ),
              ],
              ?(message == null ? null : FormMessage(message)),
            ],
          ),
        );
      },
    );
  }
}

/// The returning screen's sign-in with the account linked earlier.
class AccountSignInButtons extends StatefulWidget {
  const AccountSignInButtons({
    super.key,
    required this.token,
    required this.onSignedIn,
  });

  final String token;
  final ValueChanged<JoinedMember> onSignedIn;

  @override
  State<AccountSignInButtons> createState() => _AccountSignInButtonsState();
}

class _AccountSignInButtonsState extends State<AccountSignInButtons> {
  AccountSignInViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_viewModel == null) {
      _viewModel = AccountSignInViewModel(
        ServicesScope.of(context).accountLinker,
        token: widget.token,
      )..addListener(_onChange);
      _viewModel!.completePending();
    }
  }

  void _onChange() {
    final member = _viewModel!.member;
    if (member != null && mounted) {
      widget.onSignedIn(member);
    }
  }

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: _viewModel!,
      builder: (context, _) {
        final message = accountMessageText(l10n, _viewModel!.message);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(l10n.accountOrSignIn, textAlign: TextAlign.center),
            OutlinedButton.icon(
              key: const Key('account-sign-in-google'),
              onPressed: () => _viewModel!.signIn(SignInMethod.google),
              icon: const Icon(Icons.login),
              label: Text(l10n.signInWithGoogle),
            ),
            OutlinedButton.icon(
              key: const Key('account-sign-in-apple'),
              onPressed: () => _viewModel!.signIn(SignInMethod.apple),
              icon: const Icon(Icons.apple),
              label: Text(l10n.signInWithApple),
            ),
            ?(message == null ? null : FormMessage(message)),
          ],
        );
      },
    );
  }
}
