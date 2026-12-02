import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/core/ui/policy_links.dart';
import 'package:commandvibe/features/groups/ui/organizer_exit.dart';
import 'package:commandvibe/features/join/ui/join_view_model.dart';
import 'package:commandvibe/features/join/ui/organizer_invite.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Where an organizer goes from their own invite link: the group of the link, else of the session, else the list of their groups.
String ownLinkTarget({String? linkGroupId, String? sessionGroupId}) {
  final groupId = linkGroupId ?? sessionGroupId;
  return groupId == null ? '/org/groups' : '/g/$groupId';
}

/// Opened from the invite link: group name, then "your name" — in the game within seconds.
class JoinView extends StatefulWidget {
  const JoinView({super.key, required this.token});

  final String token;

  @override
  State<JoinView> createState() => _JoinViewState();
}

class _JoinViewState extends State<JoinView> {
  final _name = TextEditingController();
  JoinViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_viewModel == null) {
      final services = ServicesScope.of(context);
      _viewModel = JoinViewModel(
        services.join,
        token: widget.token,
        telegramSignIn: services.telegramSignIn.signIn,
        isOrganizerSignedIn: () async =>
            (await services.sessions.read())?.isOrganizer ?? false,
      )..addListener(_onChange);
      _viewModel!.load();
    }
  }

  void _onChange() {
    final personal = _viewModel!.personalName;
    if (personal != null && _name.text != personal) {
      _name.text = personal;
    }
    final member = _viewModel!.member;
    final status = _viewModel!.status;
    if (member != null &&
        (status == JoinStatus.joined || status == JoinStatus.pending) &&
        mounted) {
      ServicesScope.of(context).realtime.authChanged();
      context.go(
        status == JoinStatus.joined
            ? '/pin?g=${member.groupId}'
            : '/waiting?m=${member.id}&g=${member.groupId}',
      );
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _viewModel?.dispose();
    super.dispose();
  }

  String? _message(AppLocalizations l10n, JoinStatus status) =>
      switch (status) {
        JoinStatus.nameTaken => l10n.nameTaken,
        JoinStatus.telegramTaken => l10n.telegramTaken,
        JoinStatus.invalidName =>
          _viewModel!.nameProblem == null ? l10n.invalidName : null,
        JoinStatus.closed => l10n.inviteClosed,
        JoinStatus.personalUsed => l10n.personalLinkUsed,
        JoinStatus.full => l10n.groupFull,
        JoinStatus.consentRequired => l10n.joinConsentRequired,
        JoinStatus.networkError => l10n.networkError,
        JoinStatus.error => l10n.genericError,
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: _viewModel!,
      builder: (context, _) {
        final viewModel = _viewModel!;
        final status = viewModel.status;
        if (status == JoinStatus.loading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final message = _message(l10n, status);
        if (status == JoinStatus.closed) {
          return GlassPage(
            children: [
              FormMessage(message!),
              FilledButton(
                key: const Key('closed-member-sign-in'),
                onPressed: () => context.go('/member'),
                child: Text(l10n.welcomeMember),
              ),
            ],
          );
        }
        if (status == JoinStatus.organizerSignedIn) {
          return OrganizerInviteBody(
            groupName: viewModel.groupName,
            ownsGroup: viewModel.ownGroupId != null,
            onOpenGroups: () async {
              final session = await ServicesScope.of(context).sessions.read();
              if (context.mounted) {
                context.go(
                  viewModel.ownGroupId == null
                      ? '/org/groups?all=1'
                      : ownLinkTarget(
                          linkGroupId: viewModel.ownGroupId,
                          sessionGroupId: session?.groupId,
                        ),
                );
              }
            },
            onJoinAsPlayer: () async {
              await signOutOrganizer(ServicesScope.of(context));
              await viewModel.load();
            },
          );
        }
        return GlassPage(
          children: [
            Text(
              l10n.joinTitle(viewModel.groupName),
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(l10n.joinMembers(viewModel.memberCount)),
            TextField(
              key: const Key('join-name'),
              controller: _name,
              maxLength: maxNameLength,
              // A personal link carries the name already.
              enabled: viewModel.personalName == null,
              autofocus: viewModel.personalName == null,
              textInputAction: TextInputAction.go,
              decoration: InputDecoration(
                labelText: l10n.yourNameLabel,
                errorText: switch (viewModel.nameProblem) {
                  final problem? => fieldProblemText(
                    l10n,
                    problem,
                    max: maxNameLength,
                  ),
                  null => null,
                },
              ),
              onSubmitted: viewModel.submit,
            ),
            CheckboxListTile(
              key: const Key('join-consent'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: viewModel.consentGiven,
              onChanged: (value) => viewModel.setConsent(value ?? false),
              title: Text(l10n.joinConsentText),
            ),
            PolicyLinks(opener: ServicesScope.of(context).links),
            ?(message == null ? null : FormMessage(message)),
            FilledButton(
              key: const Key('join-submit'),
              onPressed:
                  status == JoinStatus.submitting || !viewModel.consentGiven
                  ? null
                  : () => viewModel.submit(_name.text),
              child: Text(l10n.joinAction),
            ),
            TextButton(
              onPressed: () => context.go(
                Uri(
                  path: '/join/returning',
                  queryParameters: {'t': widget.token},
                ).toString(),
              ),
              child: Text(l10n.alreadyPlaying),
            ),
          ],
        );
      },
    );
  }
}
