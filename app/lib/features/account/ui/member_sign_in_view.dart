import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/features/account/ui/member_sign_in_view_model.dart';
import 'package:commandvibe/features/organizer_auth/data/organizer_auth_repository.dart'
    show SignInMethod;
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// "I'm already playing": sign in with the linked account and pick a group; no invite link needed.
class MemberSignInView extends StatefulWidget {
  const MemberSignInView({super.key});

  @override
  State<MemberSignInView> createState() => _MemberSignInViewState();
}

class _MemberSignInViewState extends State<MemberSignInView> {
  MemberSignInViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_viewModel == null) {
      _viewModel = MemberSignInViewModel(
        ServicesScope.of(context).accountLinker,
      )..addListener(_onChange);
      _viewModel!.completePending();
    }
  }

  void _onChange() {
    final member = _viewModel!.member;
    if (member != null && mounted) {
      final services = ServicesScope.of(context);
      services.sessionEnded?.value = false;
      services.realtime.authChanged();
      context.go('/g/${member.groupId}');
    }
  }

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel!,
    builder: (context, _) =>
        MemberSignInBody(viewModel: _viewModel!, onBack: () => context.go('/')),
  );
}

/// Pure presentation of the sign-in, so it can be shown in tests without the services.
class MemberSignInBody extends StatelessWidget {
  const MemberSignInBody({
    super.key,
    required this.viewModel,
    required this.onBack,
  });

  final MemberSignInViewModel viewModel;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final busy = viewModel.busy;
    return GlassPage(
      title: l10n.memberSignInTitle,
      children: [
        if (viewModel.groups.isEmpty) ...[
          Text(l10n.memberSignInBody),
          FilledButton.icon(
            key: const Key('member-google'),
            onPressed: busy
                ? null
                : () => viewModel.signIn(SignInMethod.google),
            icon: const Icon(Icons.login),
            label: Text(l10n.signInWithGoogle),
          ),
          OutlinedButton.icon(
            key: const Key('member-apple'),
            onPressed: busy ? null : () => viewModel.signIn(SignInMethod.apple),
            icon: const Icon(Icons.apple),
            label: Text(l10n.signInWithApple),
          ),
        ] else ...[
          Text(l10n.memberPickGroup),
          for (final group in viewModel.groups)
            ListTile(
              key: Key('member-group-${group.id}'),
              title: Text(group.name),
              subtitle: Text(l10n.memberAsName(group.displayName)),
              trailing: const Icon(Icons.chevron_right),
              onTap: busy ? null : () => viewModel.choose(group),
            ),
        ],
        if (busy) const Center(child: CircularProgressIndicator()),
        ?switch (viewModel.problem) {
          MemberSignInProblem.noGroups => FormMessage(l10n.memberNoGroups),
          MemberSignInProblem.failed => FormMessage(l10n.genericError),
          null => null,
        },
        TextButton(onPressed: onBack, child: Text(l10n.memberBack)),
      ],
    );
  }
}
