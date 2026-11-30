import 'package:commandvibe/core/design/app_card.dart';
import 'package:commandvibe/features/prizes/data/prizes_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// What the group plays for; a teaser when the organizer keeps it for the final.
class PrizesCard extends StatelessWidget {
  const PrizesCard({super.key, required this.prizes});

  final Prizes prizes;

  @override
  Widget build(BuildContext context) {
    if (!prizes.hidden && prizes.isEmpty) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    return AppCard(
      key: const Key('prizes-card'),
      title: l10n.prizesTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          if (prizes.hidden)
            Text(l10n.prizesSurprise)
          else ...[
            for (var i = 0; i < prizes.places.length; i++)
              if (prizes.places[i].isNotEmpty)
                Text(l10n.prizesPlace(i + 1, prizes.places[i])),
            if (prizes.fastest case final prize?)
              Text(l10n.prizesFastest(prize)),
            if (prizes.popular case final prize?)
              Text(l10n.prizesPopular(prize)),
            if (prizes.sympathy case final prize?)
              Text(l10n.prizesSympathy(prize)),
          ],
        ],
      ),
    );
  }
}
