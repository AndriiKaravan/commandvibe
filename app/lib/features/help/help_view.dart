import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Who the help screen is written for.
enum HelpAudience { player, organizer }

/// "How to play": the rules a group needs on day one, without anyone there to explain them.
class HelpView extends StatelessWidget {
  const HelpView({super.key, required this.audience});

  final HelpAudience audience;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sections = switch (audience) {
      HelpAudience.player => [
        (Icons.today, l10n.helpDailyTitle, l10n.helpDailyBody),
        (
          Icons.emoji_events_outlined,
          l10n.helpPointsTitle,
          l10n.helpPointsBody,
        ),
        (Icons.visibility_outlined, l10n.helpRevealTitle, l10n.helpRevealBody),
        (Icons.style_outlined, l10n.helpJokersTitle, l10n.helpJokersBody),
        (Icons.casino_outlined, l10n.helpModesTitle, l10n.helpModesBody),
        (Icons.card_giftcard, l10n.helpSantaTitle, l10n.helpSantaBody),
      ],
      HelpAudience.organizer => [
        (
          Icons.rocket_launch_outlined,
          l10n.helpOrgStartTitle,
          l10n.helpOrgStartBody,
        ),
        (
          Icons.insights_outlined,
          l10n.helpOrgDuringTitle,
          l10n.helpOrgDuringBody,
        ),
        (Icons.movie_outlined, l10n.helpOrgFinalTitle, l10n.helpOrgFinalBody),
      ],
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(
          audience == HelpAudience.player
              ? l10n.helpPlayerTitle
              : l10n.helpOrganizerTitle,
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            // A handful of fixed sections: built at once so the whole page is in the semantics tree.
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                spacing: 12,
                children: [
                  for (final (icon, title, body) in sections)
                    _HelpSection(icon: icon, title: title, body: body),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HelpSection extends StatelessWidget {
  const _HelpSection({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(body, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
