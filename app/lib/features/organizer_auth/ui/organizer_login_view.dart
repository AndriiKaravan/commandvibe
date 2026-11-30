import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/features/organizer_auth/data/organizer_auth_repository.dart';
import 'package:commandvibe/features/organizer_auth/ui/organizer_login_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class OrganizerLoginView extends StatefulWidget {
  const OrganizerLoginView({super.key});

  @override
  State<OrganizerLoginView> createState() => _OrganizerLoginViewState();
}

class _OrganizerLoginViewState extends State<OrganizerLoginView> {
  OrganizerLoginViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_viewModel == null) {
      _viewModel = OrganizerLoginViewModel(
        ServicesScope.of(context).organizerAuth,
      )..addListener(_onChange);
      _viewModel!.resume();
    }
  }

  void _onChange() {
    if (_viewModel!.status == OrganizerLoginStatus.signedIn && mounted) {
      ServicesScope.of(context).realtime.authChanged();
      context.go('/org/groups');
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
        final status = _viewModel!.status;
        final busy =
            status == OrganizerLoginStatus.busy ||
            status == OrganizerLoginStatus.redirecting;
        return GlassPage(
          title: l10n.organizerSignIn,
          children: [
            AppButton.primary(
              key: const Key('sign-in-google'),
              label: l10n.signInWithGoogle,
              icon: Icons.login,
              expand: true,
              onPressed: busy ? null : _viewModel!.signIn,
            ),
            const SizedBox(height: 12),
            _AppleButton(
              onPressed: busy
                  ? null
                  : () => _viewModel!.signIn(SignInMethod.apple),
              label: l10n.signInWithApple,
            ),
            if (status == OrganizerLoginStatus.failed)
              FormMessage(l10n.signInFailed),
            FormMessage(l10n.openInBrowserHint, isError: false),
          ],
        );
      },
    );
  }
}

/// Apple's sign-in button: black with the Apple mark, as its guidelines ask.
class _AppleButton extends StatelessWidget {
  const _AppleButton({required this.onPressed, required this.label});

  final VoidCallback? onPressed;
  final String label;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    key: const Key('sign-in-apple'),
    style: FilledButton.styleFrom(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
    ),
    onPressed: onPressed,
    icon: const Icon(Icons.apple),
    label: Text(label),
  );
}
