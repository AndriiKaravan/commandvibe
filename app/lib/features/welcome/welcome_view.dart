import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/core/platform/invite_link_source.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// First screen without a session: organizer sign-in or paste an invite link.
///
/// Opened from the bot's menu, the Mini App has no invite in its launch, so it asks for one.
class WelcomeView extends StatefulWidget {
  const WelcomeView({super.key, this.fromTelegram = false, this.sessionEnded});

  final bool fromTelegram;

  /// True once the server has ended the session this device had.
  final ValueListenable<bool>? sessionEnded;

  @override
  State<WelcomeView> createState() => _WelcomeViewState();
}

class _WelcomeViewState extends State<WelcomeView> {
  final _link = TextEditingController();
  FieldProblem? _linkProblem;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  void _openLink() {
    final problem = checkInvite(_link.text);
    final token = inviteTokenFromInput(_link.text);
    if (problem != null || token == null) {
      setState(() => _linkProblem = problem ?? FieldProblem.inviteFormat);
      return;
    }
    context.go(Uri(path: '/join', queryParameters: {'t': token}).toString());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return GlassPage(
      children: [
        Text(
          widget.fromTelegram ? l10n.telegramWelcomeTitle : l10n.welcomeTitle,
          style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        Text(widget.fromTelegram ? l10n.telegramWelcomeBody : l10n.welcomeBody),
        if (widget.sessionEnded case final ended?)
          ValueListenableBuilder<bool>(
            valueListenable: ended,
            builder: (context, value, _) => value
                ? FormMessage(l10n.sessionEnded)
                : const SizedBox.shrink(),
          ),
        if (!widget.fromTelegram) ...[
          AppButton.primary(
            key: const Key('organizer-sign-in'),
            label: l10n.organizerSignIn,
            expand: true,
            onPressed: () => context.go('/org/login'),
          ),
          AppButton.secondary(
            key: const Key('member-sign-in'),
            label: l10n.welcomeMember,
            expand: true,
            onPressed: () => context.go('/member'),
          ),
          const Divider(),
        ],
        TextField(
          key: const Key('invite-link'),
          controller: _link,
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            labelText: widget.fromTelegram
                ? l10n.telegramInviteLabel
                : l10n.haveInvite,
            errorText: switch (_linkProblem) {
              final problem? => fieldProblemText(l10n, problem),
              null => null,
            },
          ),
          onSubmitted: (_) => _openLink(),
        ),
        AppButton.secondary(
          key: const Key('open-invite'),
          label: l10n.joinAction,
          expand: true,
          onPressed: _openLink,
        ),
      ],
    );
  }
}
